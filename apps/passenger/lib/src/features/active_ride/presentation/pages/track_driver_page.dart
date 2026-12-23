import 'dart:async';

import 'package:chat/chat.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_cubit.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_state.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/active_trip_exit_dialog.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/safety_report_sheet.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/track_driver_chat_tracker.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/track_driver_map_controller.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/track_driver_panel.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/trip_cancellation_dialog.dart';
import 'package:passenger/src/features/chat/chat_routes.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_profile_details_sheet.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/ride_history/ride_history_routes.dart';
import 'package:url_launcher/url_launcher.dart';

class const TrackDriverPage({
  super.key,
  required this.ride,
  required this.trackRepository,
  required this.driverProfileRepository,
  required this.chatRepositoryFactory,
  required this.sessionService,
  required this.lifecycleCoordinator,
  required this.onRideTerminated,
  this.realtimeClient,
}) extends StatefulWidget {
  final RideSnapshot ride;
  final TrackRepository trackRepository;
  final DriverProfileRepository driverProfileRepository;
  final ChatRepositoryFactory chatRepositoryFactory;
  final SessionStore sessionService;
  final AppLifecycleCoordinator lifecycleCoordinator;
  final VoidCallback onRideTerminated;
  final RealtimeWebSocketClient? realtimeClient;

  @override
  State<TrackDriverPage> createState() => _TrackDriverPageState();
}

class _TrackDriverPageState extends State<TrackDriverPage> {
  final _panelKey = GlobalKey();
  late final TrackDriverCubit _trackDriverCubit;
  late final TrackDriverMapController _mapController;
  late final TrackDriverChatTracker _chatTracker;
  Uri? _driverCallUri;

  Widget? _cachedMapView;
  StreamSubscription<Position>? _locationSubscription;
  StreamSubscription<RealtimeEvent>? _realtimeEvents;
  StreamSubscription<RealtimeConnectionState>? _realtimeStates;
  bool _initialized = false;
  bool _hasHandledTerminalState = false;
  bool _isCancellingTrip = false;
  RideStatus? _lastAnnouncedStatus;

  @override
  void initState() {
    super.initState();
    _trackDriverCubit = BlocProvider.of<TrackDriverCubit>(context);
    widget.realtimeClient?.setActiveTripResyncHandler(
      _trackDriverCubit.resyncActiveTrip,
    );
    _mapController = TrackDriverMapController(
      pickupLatitude: widget.ride.pickupLatitude ?? 0.0,
      pickupLongitude: widget.ride.pickupLongitude ?? 0.0,
      dropoffLatitude: widget.ride.dropoffLatitude ?? 0.0,
      dropoffLongitude: widget.ride.dropoffLongitude ?? 0.0,
      resolveRouteColor: () => context.colorScheme.onSurface,
      resolveViewportPadding: () => EdgeInsets.fromLTRB(
        40,
        MediaQuery.paddingOf(context).top + 72,
        40,
        (_panelKey.currentContext?.size?.height ?? 320) +
            MediaQuery.paddingOf(context).bottom +
            32,
      ),
      isMounted: () => mounted,
    );
    _chatTracker = TrackDriverChatTracker(
      rideId: widget.ride.id,
      chatRepositoryFactory: widget.chatRepositoryFactory,
      sessionService: widget.sessionService,
      lifecycleCoordinator: widget.lifecycleCoordinator,
    )..start();
    _listenToRealtime();
    unawaited(_loadDriverContact());
    // Trip status must not wait on the map: without a map token or after a
    // native map failure the passenger still needs status and completion.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startTracking();
    });
  }

  Future<void> _loadDriverContact() async {
    final callUri = await _trackDriverCubit.driverCallUri(widget.ride.id);
    if (!mounted || callUri == _driverCallUri) return;
    setState(() => _driverCallUri = callUri);
  }

  Future<void> _callDriver() async {
    final callUri = _driverCallUri;
    if (callUri == null) return;
    var opened = false;
    try {
      opened = await launchUrl(callUri);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      AppSnackBar.show(
        context,
        'Unable to open the phone app. Try messaging your driver.',
        tone: AppSnackBarTone.error,
      );
    }
  }

  void _listenToRealtime() {
    final client = widget.realtimeClient;
    if (client == null) return;
    _trackDriverCubit.setRealtimeConnected(client.isConnected);
    _chatTracker.setRealtimeConnected(client.isConnected);
    _realtimeStates = client.states.listen((state) {
      final connected = state is RealtimeConnected;
      _trackDriverCubit.setRealtimeConnected(connected);
      _chatTracker.setRealtimeConnected(connected);
    });
    _realtimeEvents = client.events.listen((event) {
      if (event is ChatMessageCreatedEvent) {
        _chatTracker.onChatMessage(event.envelope.scope.roomId);
        return;
      }
      final rideId = event.envelope.scope.rideId;
      if (rideId == null) return;
      switch (event) {
        case DriverLocationUpdatedEvent():
          final location = driverLocationFromRealtimePayload(
            event.envelope.payload,
          );
          if (location == null) return;
          unawaited(
            _trackDriverCubit.applyRealtimeDriverLocation(
              rideId: rideId,
              location: location,
            ),
          );
        case RideStatusChangedEvent():
          unawaited(_trackDriverCubit.onRealtimeRideStatusChanged(rideId));
        default:
          break;
      }
    });
  }

  @override
  void dispose() {
    if (_hasHandledTerminalState || !_trackDriverCubit.state.isTracking) {
      widget.realtimeClient?.setActiveTripResyncHandler(null);
    }
    unawaited(_locationSubscription?.cancel());
    unawaited(_realtimeEvents?.cancel());
    unawaited(_realtimeStates?.cancel());
    _trackDriverCubit.setRealtimeConnected(false);
    _chatTracker.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onMapCreated(AppMapController controller) {
    _mapController.onMapCreated(controller);
  }

  void _startTracking() {
    if (_initialized) return;
    _initialized = true;
    final passengerLat = widget.ride.pickupLatitude ?? 0.0;
    final passengerLng = widget.ride.pickupLongitude ?? 0.0;

    if (_locationSubscription case final subscription?) {
      unawaited(subscription.cancel());
    }
    _locationSubscription = LocationService.getPositionStream().listen((
      position,
    ) {
      unawaited(
        _trackDriverCubit.publishPassengerLocation(
          rideId: widget.ride.id,
          latitude: position.latitude,
          longitude: position.longitude,
        ),
      );
    }, onError: (_) {});

    unawaited(
      _trackDriverCubit.startTracking(
        startLat: passengerLat,
        startLng: passengerLng,
        endLat: passengerLat,
        endLng: passengerLng,
        rideId: widget.ride.id,
        driverId: widget.ride.driverId ?? '',
        driverName: widget.ride.driverName ?? '',
        vehiclePlate: widget.ride.plateNumber ?? '',
        vehicleType: widget.ride.vehicleType ?? '',
        destinationLat: widget.ride.dropoffLatitude ?? 0.0,
        destinationLng: widget.ride.dropoffLongitude ?? 0.0,
      ),
    );
  }

  bool _shouldListenForMapOrTerminal(
    TrackDriverState previous,
    TrackDriverState current,
  ) {
    if (current.isTerminal) return true;
    if (!current.isTracking) return false;
    return previous.driverLatitude != current.driverLatitude ||
        previous.driverLongitude != current.driverLongitude ||
        previous.trackingStatus != current.trackingStatus ||
        previous.activeVehicleType != current.activeVehicleType ||
        !identical(previous.activeRoutePoints, current.activeRoutePoints);
  }

  bool _shouldRebuildPanel(
    TrackDriverState previous,
    TrackDriverState current,
  ) {
    return previous.isTracking != current.isTracking ||
        previous.isInTransit != current.isInTransit ||
        previous.hasArrived != current.hasArrived ||
        previous.trackingEta != current.trackingEta ||
        previous.activeDriverName != current.activeDriverName ||
        previous.activeVehicleType != current.activeVehicleType ||
        previous.activeVehiclePlate != current.activeVehiclePlate;
  }

  String _vehicleTypeOf(TrackDriverState state) =>
      state.activeVehicleType.isNotEmpty
      ? state.activeVehicleType
      : widget.ride.vehicleType ?? '';

  void _handleTrackState(BuildContext context, TrackDriverState state) {
    switch (state) {
      case DriverEnRoute(
            :final driverLat,
            :final driverLng,
            :final routePoints,
            :final status,
          ) ||
          TripInProgress(
            :final driverLat,
            :final driverLng,
            :final routePoints,
            :final status,
          ):
        if (_lastAnnouncedStatus != null && _lastAnnouncedStatus != status) {
          if (status == RideStatus.arrived) {
            unawaited(HapticFeedback.mediumImpact());
          } else if (status == RideStatus.inTransit) {
            unawaited(HapticFeedback.lightImpact());
          }
        }
        _lastAnnouncedStatus = status;
        unawaited(
          _mapController.update(
            TrackDriverMapUpdate(
              driverLatitude: driverLat,
              driverLongitude: driverLng,
              routePoints: routePoints,
              status: status,
              vehicleType: _vehicleTypeOf(state),
            ),
          ),
        );
      case TripCompleted(:final driverId, :final driverName):
        if (_hasHandledTerminalState) return;
        _hasHandledTerminalState = true;
        unawaited(HapticFeedback.mediumImpact());
        widget.realtimeClient?.setActiveTripResyncHandler(null);
        widget.onRideTerminated();
        TripCompletionRoute(
          $extra: TripCompletionRouteExtra(
            ride: widget.ride.copyWith(
              status: 'completed',
              driverId: driverId,
              driverName: driverName,
            ),
          ),
        ).pushReplacement(context);
      case TrackDriverCanceled(:final canceledByPassenger, :final message):
        if (_hasHandledTerminalState) return;
        _hasHandledTerminalState = true;
        widget.realtimeClient?.setActiveTripResyncHandler(null);
        widget.onRideTerminated();
        if (!mounted) return;
        if (canceledByPassenger) {
          const HomeRoute().go(context);
          return;
        }
        final notice = message.trim().isEmpty
            ? 'Your driver cancelled this trip.'
            : message.trim();
        unawaited(
          _returnHomeAfterNotice(
            title: 'Trip cancelled',
            picture: AppVehiclePicture.cancelled(
              _vehicleTypeOf(state),
              size: 80,
            ),
            message: '$notice You can book another ride from home.',
          ),
        );
      case TrackDriverEmergencyStopped():
        if (_hasHandledTerminalState) return;
        _hasHandledTerminalState = true;
        widget.realtimeClient?.setActiveTripResyncHandler(null);
        widget.onRideTerminated();
        if (mounted) const HomeRoute().go(context);
      case RideFailed(:final message):
        if (_hasHandledTerminalState) return;
        _hasHandledTerminalState = true;
        widget.realtimeClient?.setActiveTripResyncHandler(null);
        widget.onRideTerminated();
        if (!mounted) return;
        final notice = message.trim().isEmpty
            ? 'This trip is no longer active.'
            : message.trim();
        unawaited(
          _returnHomeAfterNotice(title: 'Trip unavailable', message: notice),
        );
      case Idle() || SearchingDriver():
        return;
    }
  }

  Future<void> _returnHomeAfterNotice({
    required String title,
    required String message,
    Widget? picture,
  }) async {
    await showAppConfirmDialog(
      context,
      title: title,
      message: message,
      picture: picture,
      confirmLabel: 'Back to home',
      confirmButtonKey: const ValueKey<String>('passenger-trip-ended-home'),
      tone: AppConfirmDialogTone.warning,
      barrierDismissible: false,
    );
    if (mounted) const HomeRoute().go(context);
  }

  Future<void> _openChat(TrackDriverState state) async {
    final passengerId = await widget.sessionService.readPassengerId() ?? '';
    if (!mounted) return;
    final peerDriverName = state.activeDriverName.isNotEmpty
        ? state.activeDriverName
        : widget.ride.displayDriverName;
    await _chatTracker.markMessagesRead();
    if (!mounted) return;
    await DriverChatRoute(
      $extra: DriverChatRouteExtra(
        roomId: widget.ride.id,
        userId: passengerId,
        peerId: widget.ride.driverId ?? '',
        peerName: peerDriverName,
      ),
    ).push<void>(context);
    if (!mounted) return;
    await _chatTracker.markMessagesRead();
    await _chatTracker.refreshUnreadCount();
  }

  Future<void> _cancelTripRequest({required String reason}) async {
    if (_isCancellingTrip || !mounted) return;

    setState(() => _isCancellingTrip = true);
    var canceled = false;
    try {
      canceled = await _trackDriverCubit.cancelTripRequest(reason: reason);
    } catch (_) {
      canceled = false;
    } finally {
      if (mounted) setState(() => _isCancellingTrip = false);
    }
    if (mounted && !canceled) {
      AppSnackBar.show(
        context,
        'Unable to cancel the ride. Try again.',
        isError: true,
      );
    }
  }

  Future<void> _handleBackNavigation() async {
    if (!_trackDriverCubit.state.isTracking) {
      if (mounted) const HomeRoute().go(context);
      return;
    }

    final driverName = _trackDriverCubit.state.activeDriverName.isNotEmpty
        ? _trackDriverCubit.state.activeDriverName
        : widget.ride.displayDriverName;

    final action = await showDialog<ActiveTripExitAction>(
      context: context,
      builder: (_) => ActiveTripExitDialog(
        driverName: driverName,
        canCancel: !_trackDriverCubit.state.isInTransit,
      ),
    );

    if (!mounted || action == null) return;
    switch (action) {
      case ActiveTripExitAction.keepTracking:
        return;
      case ActiveTripExitAction.cancel:
        await _handleCancelTrip();
      case ActiveTripExitAction.minimize:
        const HomeRoute().go(context);
    }
  }

  Future<void> _handleCancelTrip() async {
    if (_isCancellingTrip) return;
    final reason = await showTripCancellationSheet(context);
    if (reason == null || !mounted) return;
    await _cancelTripRequest(reason: reason);
  }

  Future<void> _handleEmergencyStop() async {
    final reason = await showAppEmergencyStopSheet(
      context,
      onCallEmergencyServices: () =>
          unawaited(launchUrl(Uri(scheme: 'tel', path: '911'))),
    );
    if (reason == null || !mounted) return;
    final stopped = await _trackDriverCubit.emergencyStopRequest(
      reason: reason,
    );
    if (!stopped && mounted) {
      AppSnackBar.show(
        context,
        'Unable to end the trip. Try again.',
        tone: AppSnackBarTone.error,
      );
    }
  }

  void _openDriverProfile() {
    final driverId = widget.ride.driverId?.trim() ?? '';
    if (driverId.isEmpty) return;
    final state = _trackDriverCubit.state;
    unawaited(
      showDriverProfileSheet(
        context,
        driverId: driverId,
        driverName: state.activeDriverName.isNotEmpty
            ? state.activeDriverName
            : widget.ride.displayDriverName,
        vehicleType: _vehicleTypeOf(state),
        plateNumber: state.activeVehiclePlate.isNotEmpty
            ? state.activeVehiclePlate
            : widget.ride.plateNumber ?? '',
        rating: widget.ride.displayDriverRating ?? '',
        repository: widget.driverProfileRepository,
      ),
    );
  }

  Future<void> _handleReportDriverPressed() async {
    final state = _trackDriverCubit.state;
    await showSafetyReportSheet(
      context,
      rideId: widget.ride.id,
      driverName: state.activeDriverName.isNotEmpty
          ? state.activeDriverName
          : widget.ride.displayDriverName,
      vehiclePlate: state.activeVehiclePlate.isNotEmpty
          ? state.activeVehiclePlate
          : widget.ride.plateNumber ?? '',
      vehicleType: _vehicleTypeOf(state),
      trackRepository: widget.trackRepository,
    );
  }

  @override
  Widget build(BuildContext context) {
    final passengerLat = widget.ride.pickupLatitude ?? 0.0;
    final passengerLng = widget.ride.pickupLongitude ?? 0.0;

    return BlocListener<TrackDriverCubit, TrackDriverState>(
      listenWhen: _shouldListenForMapOrTerminal,
      listener: _handleTrackState,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          unawaited(_handleBackNavigation());
        },
        child: Scaffold(
          backgroundColor: context.colorScheme.surface,
          body: MapStage(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    color: context.colorScheme.surfaceContainerHighest,
                    child: SizedBox.expand(
                      child: _cachedMapView ??= MapProvider.buildMapView(
                        latitude: passengerLat,
                        longitude: passengerLng,
                        zoom: 14.5,
                        interactive: true,
                        onMapCreated: _onMapCreated,
                        onMapLoaded: _mapController.onMapReady,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    top: true,
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: AppMapBackButton(
                          onPressed: () => unawaited(_handleBackNavigation()),
                        ),
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: MapStageSheet(
                    child: SafeArea(
                      top: false,
                      child: BlocBuilder<TrackDriverCubit, TrackDriverState>(
                        buildWhen: _shouldRebuildPanel,
                        builder: (context, state) {
                          final isInTransit = state.isInTransit;
                          final hasArrived = state.hasArrived;
                          final statusTitle = !state.isTracking
                              ? 'Updating trip status…'
                              : isInTransit
                              ? 'On your trip'
                              : hasArrived
                              ? 'Meet your driver'
                              : 'Driver is on the way';
                          final statusSubtitle = isInTransit
                              ? widget.ride.dropoffName
                              : widget.ride.pickupName;
                          final etaText = switch (state) {
                            DriverEnRoute(:final eta) when !hasArrived => eta,
                            TripInProgress(:final eta) => eta,
                            _ => '',
                          };
                          final driverName = state.isTracking
                              ? state.activeDriverName
                              : null;
                          final vehicleSummary = state.isTracking
                              ? [
                                      _vehicleTypeOf(state),
                                      state.activeVehiclePlate,
                                    ]
                                    .where((value) => value.trim().isNotEmpty)
                                    .join(' · ')
                              : null;

                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final isWide = constraints.maxWidth > 600.0;
                              return ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: isWide ? 600.0 : double.infinity,
                                  maxHeight: constraints.maxHeight * 0.65,
                                ),
                                child: SingleChildScrollView(
                                  key: _panelKey,
                                  child: ValueListenableBuilder<int>(
                                    valueListenable: _chatTracker.unreadCount,
                                    builder: (_, unreadCount, _) =>
                                        TrackDriverPanel(
                                          ride: widget.ride,
                                          statusTitle: statusTitle,
                                          statusSubtitle: statusSubtitle,
                                          etaText: etaText,
                                          driverName: driverName,
                                          vehicleSummary: vehicleSummary,
                                          driverRating:
                                              widget.ride.displayDriverRating,
                                          unreadChatMessagesCount: unreadCount,
                                          showContactActions: true,
                                          isCancellingTrip: _isCancellingTrip,
                                          hasArrived: hasArrived,
                                          isInTransit: isInTransit,
                                          onChatDriverPressed: () =>
                                              _openChat(state),
                                          onCallDriverPressed:
                                              _driverCallUri == null
                                              ? null
                                              : () => unawaited(_callDriver()),
                                          onDriverProfilePressed:
                                              (widget.ride.driverId ?? '')
                                                  .trim()
                                                  .isEmpty
                                              ? null
                                              : _openDriverProfile,
                                          onReportDriverPressed: () =>
                                              unawaited(
                                                _handleReportDriverPressed(),
                                              ),
                                          onCancelTripPressed:
                                              _handleCancelTrip,
                                          onEmergencyStopPressed: () =>
                                              unawaited(_handleEmergencyStop()),
                                        ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
