import 'dart:async';
import 'dart:developer' as dev;

import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart' hide Route;
import 'package:passenger/src/app/navigation/safe_navigation.dart';
import 'package:passenger/src/features/active_ride/active_ride_routes.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/auth/presentation/widgets/booking_auth_bottom_sheet.dart';
import 'package:passenger/src/features/booking/booking.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/booking/domain/entities/booking_draft.dart';
import 'package:passenger/src/features/booking/domain/repositories/fare_repository.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking_draft/booking_draft_cubit.dart';
import 'package:passenger/src/features/booking/presentation/bloc/fare_estimate/fare_estimate_cubit.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_options_panel.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_tip_selector.dart';
import 'package:passenger/src/features/booking/presentation/widgets/route_map_fitter.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';

const double minimumTripDistanceKm = 0.05;

@visibleForTesting
String refreshedOfferText({
  required String currentText,
  required double? previousMinimum,
  required double refreshedMinimum,
}) {
  final currentOffer = double.tryParse(currentText.trim());
  final hasExplicitOffer =
      previousMinimum != null &&
      currentOffer != null &&
      currentOffer > previousMinimum;
  if (hasExplicitOffer && currentOffer >= refreshedMinimum) {
    return currentText.trim();
  }
  return refreshedMinimum.toStringAsFixed(2);
}

const String destinationAtPickupMessage =
    'Destination is too close to your pickup. Choose another place.';

class RideSelectionPage extends StatefulWidget {
  const RideSelectionPage({
    super.key,
    required this.destination,
    this.distance,
    this.duration,
    this.distanceKm,

    this.pickupAddress,
    this.pickupLatitude,
    this.pickupLongitude,
    this.initialTipAmount = 0,
    this.initialNotes = '',
    this.initialPassengerCount = 1,
    required this.fareRepository,
    this.placeFromCoordinates,
  });

  final Place destination;
  final String? distance;
  final String? duration;
  final double? distanceKm;

  final String? pickupAddress;
  final double? pickupLatitude;
  final double? pickupLongitude;
  final int initialTipAmount;
  final String initialNotes;
  final int initialPassengerCount;
  final FareRepository fareRepository;
  final Future<Place?> Function(double latitude, double longitude)?
  placeFromCoordinates;

  @override
  State<RideSelectionPage> createState() => _RideSelectionPageState();
}

class _RideSelectionPageState extends State<RideSelectionPage> {
  late int _selectedTipAmount;
  late int _passengerCount;
  FareDiscount _fareDiscount = FareDiscount.none;
  final TextEditingController _customFareController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  FareEstimate? _fareResult;
  String? _fareError;
  String? _customFareError;
  bool _isLoadingFare = true;
  bool _isRefreshingFare = false;
  bool _isStartingBooking = false;
  final _panelKey = GlobalKey();
  late final _routeFitter = RouteMapFitter(
    resolveInsets: () => mounted ? routeMapInsetsOf(context, _panelKey) : null,
  );
  AppMapController? _mapController;
  AppMapController? _drawnController;
  Widget? _cachedMapView;
  Route? _route;
  Future<Route?>? _routeRequest;
  late final FareEstimateCubit _fareEstimateCubit;
  bool _isResolvingPickup = true;
  ({double lat, double lng})? _resolvedPickup;
  String? _resolvedPickupAddress;
  Future<void>? _pickupAddressRequest;

  ({double lat, double lng})? get _pickupCoordinate {
    final latitude = widget.pickupLatitude;
    final longitude = widget.pickupLongitude;
    if (latitude != null && longitude != null) {
      return (lat: latitude, lng: longitude);
    }
    final resolvedPickup = _resolvedPickup;
    if (resolvedPickup != null) return resolvedPickup;
    final position = LocationService.lastPosition;
    if (position == null) return null;
    return (lat: position.latitude, lng: position.longitude);
  }

  String? get _pickupAddress {
    final address = widget.pickupAddress?.trim();
    if (address != null && address.isNotEmpty) return address;
    return _resolvedPickupAddress;
  }

  String get _pickupLabel => _pickupAddress ?? 'Current location';

  void _resolvePickupAddress() {
    final address = widget.pickupAddress?.trim();
    final pickup = _pickupCoordinate;
    if ((address != null && address.isNotEmpty) || pickup == null) return;
    _pickupAddressRequest ??= _lookupPickupAddress(pickup);
  }

  Future<void> _lookupPickupAddress(({double lat, double lng}) pickup) async {
    final place = await () async {
      try {
        final lookup =
            widget.placeFromCoordinates ?? MapProvider.getPlaceFromCoordinates;
        return await lookup(pickup.lat, pickup.lng);
      } catch (_) {
        return null;
      }
    }();
    final name = place?.displayName.trim() ?? '';
    if (!mounted || name.isEmpty) {
      _pickupAddressRequest = null;
      return;
    }
    setState(() => _resolvedPickupAddress = name);
  }

  String get _distanceLabel {
    final route = _route;
    if (route != null && route.distanceKm > 0) {
      return DistanceFormatter.fromKilometers(route.distanceKm);
    }
    return widget.distance ?? '';
  }

  String get _durationLabel {
    final route = _route;
    if (route != null && route.durationSeconds > 0) {
      return '${(route.durationSeconds / 60.0).ceil()} min';
    }
    return widget.duration ?? '';
  }

  bool get _isDestinationAtPickup {
    final pickup = _pickupCoordinate;
    if (pickup == null) return false;
    final gapKm = MapNativeService.calculateHaversine(
      pickup.lat,
      pickup.lng,
      widget.destination.latitude,
      widget.destination.longitude,
    );
    return gapKm < minimumTripDistanceKm;
  }

  double? get _effectiveDistanceKm =>
      _positiveValue(_route?.distanceKm) ?? _positiveValue(widget.distanceKm);

  double? get _effectiveDurationMinutes {
    final route = _route;
    if (route != null && route.durationSeconds > 0) {
      return route.durationSeconds / 60.0;
    }
    final duration = widget.duration;
    return duration == null ? null : _parseDurationMinutes(duration);
  }

  double? get _minimumFare => _fareResult?.totalFare;

  double get _baseFare {
    return double.tryParse(_customFareController.text) ?? _minimumFare ?? 0;
  }

  double get _totalFare => _baseFare + _selectedTipAmount;

  @override
  void initState() {
    super.initState();
    _fareEstimateCubit = FareEstimateCubit(repository: widget.fareRepository);
    _selectedTipAmount =
        RideTipSelector.tipOptions.contains(widget.initialTipAmount)
        ? widget.initialTipAmount
        : 0;
    _passengerCount = passengerCountOrOne(widget.initialPassengerCount);
    _notesController.text = widget.initialNotes.length > 160
        ? widget.initialNotes.substring(0, 160)
        : widget.initialNotes;
    final profileCubit = BlocProvider.of<ProfileCubit>(context);
    unawaited(profileCubit.loadProfile(refreshRemote: false));
    if (profileCubit.state.name.trim().isEmpty &&
        BlocProvider.of<SessionBloc>(context).state is AuthenticatedSession) {
      unawaited(profileCubit.loadProfile());
    }
    if (_pickupCoordinate != null) {
      _isResolvingPickup = false;
      _resolvePickupAddress();
      unawaited(_initializeTripDetails());
    } else {
      unawaited(_resolvePickupLocation());
    }
  }

  Future<void> _resolvePickupLocation() async {
    try {
      final position = await LocationService.getCurrentPosition();
      if (!mounted) return;
      if (position != null) {
        setState(() {
          _resolvedPickup = (lat: position.latitude, lng: position.longitude);
          _isResolvingPickup = false;
        });
        _resolvePickupAddress();
        await _initializeTripDetails();
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _isResolvingPickup = false);
    await _initializeTripDetails();
  }

  Future<void> _initializeTripDetails() async {
    if (!mounted) return;
    if (BlocProvider.of<SessionBloc>(context).state is! AuthenticatedSession) {
      setState(() {
        _isLoadingFare = false;
        _fareError = null;
        _fareResult = null;
        _customFareController.clear();
      });
      return;
    }
    if (_isDestinationAtPickup) {
      setState(() {
        _isLoadingFare = false;
        _fareError = destinationAtPickupMessage;
        _fareResult = null;
        _customFareController.clear();
      });
      return;
    }
    if (mounted) {
      setState(() {
        _isLoadingFare = true;
        _fareError = null;
        _customFareError = null;
      });
    }

    try {
      await _loadRoute();
      if (!mounted) return;
      unawaited(_drawRoute());

      final distanceKm = _effectiveDistanceKm;
      final durationMinutes = _effectiveDurationMinutes;
      if (distanceKm == null || durationMinutes == null) {
        setState(() {
          _isLoadingFare = false;
          _fareError = 'Unable to find a route for this trip.';
          _fareResult = null;
          _customFareController.clear();
        });
        return;
      }

      await _fetchServerFareQuotes(
        distanceKm: distanceKm,
        durationMinutes: durationMinutes,
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingFare = false;
          _fareError = 'Unable to load the fare. Try again.';
          _fareResult = null;
          _customFareController.clear();
        });
      }
    }
  }

  Future<Route?> _loadRoute() async {
    if (!mounted ||
        BlocProvider.of<SessionBloc>(context).state is! AuthenticatedSession) {
      return null;
    }
    final cachedRoute = _route;
    if (cachedRoute != null) return cachedRoute;

    final ongoingRequest = _routeRequest;
    if (ongoingRequest != null) return ongoingRequest;

    final pickup = _pickupCoordinate;
    if (pickup == null) return null;

    final request = MapProvider.getRoute(
      pickup.lat,
      pickup.lng,
      widget.destination.latitude,
      widget.destination.longitude,
      preference: RoutePreference.shortest,
    );
    _routeRequest = request;
    try {
      final route = await request;
      if (route != null && mounted) {
        setState(() => _route = route);
      }
      return route;
    } finally {
      if (identical(_routeRequest, request)) {
        _routeRequest = null;
      }
    }
  }

  Future<void> _fetchServerFareQuotes({
    required double distanceKm,
    required double durationMinutes,
  }) async {
    final pickup = _pickupCoordinate;
    if (pickup == null) return;
    await _fareEstimateCubit.estimate(
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      originLatitude: pickup.lat,
      originLongitude: pickup.lng,
      destinationLatitude: widget.destination.latitude,
      destinationLongitude: widget.destination.longitude,
      discount: _fareDiscount,
      passengerCount: _passengerCount,
    );
  }

  void _onDiscountSelected(FareDiscount discount) {
    if (!mounted || discount == _fareDiscount) return;
    setState(() => _fareDiscount = discount);
    _refreshFare();
  }

  void _onPassengerCountChanged(int count) {
    if (!mounted || count == _passengerCount) return;
    final minimumFare = _minimumFare;
    setState(() {
      _passengerCount = count;
      if (minimumFare != null) {
        _customFareController.text = minimumFare.toStringAsFixed(2);
      }
    });
    _refreshFare();
  }

  void _refreshFare() {
    final distanceKm = _effectiveDistanceKm;
    final durationMinutes = _effectiveDurationMinutes;
    if (distanceKm == null || durationMinutes == null) return;
    unawaited(
      _fetchServerFareQuotes(
        distanceKm: distanceKm,
        durationMinutes: durationMinutes,
      ),
    );
  }

  void _retryFareCalculation() {
    unawaited(_initializeTripDetails());
  }

  static double? _positiveValue(double? value) {
    return value != null && value.isFinite && value > 0 ? value : null;
  }

  static double? _parseDurationMinutes(String rawDuration) {
    final value = rawDuration.trim().toLowerCase();
    if (value.isEmpty) return null;

    final hours = double.tryParse(
      RegExp(r'(\d+(?:\.\d+)?)\s*h').firstMatch(value)?.group(1) ?? '',
    );
    final minutes = double.tryParse(
      RegExp(r'(\d+(?:\.\d+)?)\s*m').firstMatch(value)?.group(1) ?? '',
    );
    if (hours != null || minutes != null) {
      final totalMinutes = (hours ?? 0) * 60 + (minutes ?? 0);
      return _positiveValue(totalMinutes);
    }

    final numericValue = double.tryParse(
      value.replaceAll(RegExp(r'[^0-9.]'), ''),
    );
    return _positiveValue(numericValue);
  }

  void _onCustomFareChanged(String value) {
    final minimumFare = _minimumFare;
    if (minimumFare == null) return;
    final enteredFare = double.tryParse(value);
    setState(() {
      _customFareError = enteredFare == null
          ? 'Enter a valid amount.'
          : enteredFare < minimumFare
          ? 'Offer must be at least ${formatPesoAmount(minimumFare)}.'
          : null;
    });
  }

  double? get _selectedFare => double.tryParse(_customFareController.text);

  void _onTipSelected(int amount) {
    if (!mounted) return;
    setState(() => _selectedTipAmount = amount);
  }

  void _onNotesChanged(String _) {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _handleBookPressed() async {
    if (_isStartingBooking) return;
    final sessionState = BlocProvider.of<SessionBloc>(context).state;
    if (sessionState is! AuthenticatedSession) {
      BlocProvider.of<BookingDraftCubit>(context).save(
        BookingDraft(
          destination: widget.destination,
          pickupAddress: _pickupAddress,
          tipAmount: _selectedTipAmount,
          notes: _notesController.text.trim(),
          passengerCount: _passengerCount,
        ),
      );
      _isStartingBooking = true;
      try {
        final action = await showBookingAuthBottomSheet(context);
        if (!mounted || action == null) return;
        switch (action) {
          case BookingAuthAction.signIn:
            unawaited(const SignInRoute().push<void>(context));
          case BookingAuthAction.signUp:
            unawaited(const SignUpRoute().push<void>(context));
        }
      } finally {
        _isStartingBooking = false;
      }
      return;
    }

    final fare = _selectedFare;
    final minimumFare = _minimumFare;
    if (fare == null ||
        minimumFare == null ||
        fare < minimumFare ||
        _fareEstimateCubit.state is FareEstimateLoading) {
      return;
    }
    final totalFare = fare + _selectedTipAmount;

    final bookingBloc = BlocProvider.of<BookingBloc>(context);
    if (bookingBloc.state.isBlockingBooking ||
        bookingBloc.hasActiveBooking ||
        bookingBloc.hasActiveDriverSearch) {
      AppSnackBar.show(
        context,
        'You already have a booking request in progress.',
        tone: AppSnackBarTone.warning,
        actionLabel: 'View',
        onAction: () => _openActiveBooking(bookingBloc),
      );
      return;
    }

    final pickup = _pickupCoordinate;
    final distanceKm = _effectiveDistanceKm;
    final durationMinutes = _effectiveDurationMinutes;
    if (pickup == null || distanceKm == null || durationMinutes == null) {
      return;
    }
    final note = _notesController.text.trim();
    final passengerNote = note.length > 160 ? note.substring(0, 160) : note;
    _isStartingBooking = true;
    BlocProvider.of<BookingDraftCubit>(context).clear();
    unawaited(HapticFeedback.lightImpact());
    try {
      _resolvePickupAddress();
      await _pickupAddressRequest?.timeout(
        const Duration(seconds: 3),
        onTimeout: () {},
      );
      if (!mounted) return;
      await FindingDriverRoute(
        $extra: FindingDriverRouteExtra(
          fare: totalFare,
          baseFare: fare,
          tipAmount: _selectedTipAmount,
          destination: widget.destination,
          distance: _distanceLabel,
          duration: _durationLabel,
          distanceKm: distanceKm,
          durationMinutes: durationMinutes,
          pickupAddress: _pickupLabel,
          pickupLat: pickup.lat,
          pickupLng: pickup.lng,
          passengerNote: passengerNote,
          fareDiscount: _fareDiscount,
          passengerCount: _passengerCount,
        ),
      ).push<void>(context);
    } finally {
      _isStartingBooking = false;
    }
  }

  void _openActiveBooking(BookingBloc bookingBloc) {
    if (!mounted) return;
    final state = bookingBloc.state;
    if (state is BookingDriverMatched) {
      final rideId = state.rideId?.trim() ?? '';
      if (rideId.isNotEmpty) {
        unawaited(
          TrackDriverRoute($extra: TrackDriverRouteExtra.rideId(rideId))
              .push<void>(context),
        );
        return;
      }
    }
    if (state is BookingRideRecovered) {
      final rideId = state.rideId.trim();
      if (rideId.isNotEmpty) {
        unawaited(
          TrackDriverRoute($extra: TrackDriverRouteExtra.rideId(rideId))
              .push<void>(context),
        );
        return;
      }
    }
    final activeSearch = bookingBloc.activeDriverSearch;
    if (activeSearch != null) {
      final trip = activeSearch.trip;
      unawaited(
        FindingDriverRoute(
          $extra: FindingDriverRouteExtra(
            fare: trip.fare,
            destination: trip.destination,
            distance: trip.distance,
            duration: trip.duration,
            distanceKm: activeSearch.distanceKm,
            durationMinutes: activeSearch.durationMinutes,
            pickupAddress: trip.pickupAddress,
            pickupLat: activeSearch.pickupLat,
            pickupLng: activeSearch.pickupLng,
            passengerNote: trip.passengerNote,
            fareDiscount: trip.fareDiscount,
            passengerCount: trip.passengerCount,
          ),
        ).push<void>(context),
      );
      return;
    }
    const HomeRoute().go(context);
  }

  @override
  void dispose() {
    unawaited(_fareEstimateCubit.close());
    _routeFitter.dispose();
    _customFareController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _drawRoute() async {
    final controller = _mapController;
    final pickup = _pickupCoordinate;
    if (controller == null || pickup == null) return;
    final start = LatLng(pickup.lat, pickup.lng);
    final end = LatLng(
      widget.destination.latitude,
      widget.destination.longitude,
    );
    final routeColor = context.colorScheme.onSurface;
    if (_route == null) _routeFitter.showRoute([start, end]);

    try {
      final route = await _loadRoute();
      if (!mounted ||
          route == null ||
          !route.hasGeometry ||
          !identical(controller, _mapController) ||
          identical(controller, _drawnController)) {
        return;
      }
      _drawnController = controller;
      _routeFitter.showRoute([
        start,
        end,
        for (final point in route.validPolylinePoints)
          LatLng(point[1], point[0]),
      ]);
      await MapProvider.addMarker(
        controller,
        start.latitude,
        start.longitude,
        isOrigin: true,
        color: TripMapMarkerStyle.ownLocation,
      );
      await MapProvider.addMarker(
        controller,
        end.latitude,
        end.longitude,
        isOrigin: false,
        color: TripMapMarkerStyle.tripLocation,
      );
      await MapProvider.addPolylineBuffer(
        controller,
        route.coordinateBuffer,
        color: routeColor,
        width: 5.0,
      );
    } catch (error) {
      if (identical(controller, _drawnController)) _drawnController = null;
      dev.log('Error drawing route preview: $error');
    }
  }

  Widget _buildMapView(double latitude, double longitude) {
    return _cachedMapView ??= MapProvider.buildMapView(
      latitude: latitude,
      longitude: longitude,
      zoom: 13.5,
      interactive: true,
      onUserGesture: _routeFitter.onUserGesture,
      onMapCreated: (controller) {
        _mapController = controller;
        _routeFitter.attach(controller);
        unawaited(_drawRoute());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final requiresSignIn = context.select<SessionBloc, bool>(
      (bloc) => bloc.state is! AuthenticatedSession,
    );
    final pickup = _pickupCoordinate;
    if (pickup == null && !requiresSignIn) {
      return Scaffold(
        backgroundColor: context.colorScheme.surface,
        appBar: AppBar(
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                const HomeRoute().go(context);
              }
            },
            icon: const AppIcon(AppIcons.arrowLeft),
          ),
        ),
        body: Center(
          child: _isResolvingPickup
              ? const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Getting your current location…'),
                  ],
                )
              : const Text('Your location is unavailable.'),
        ),
      );
    }
    final defaultLat = pickup?.lat ?? widget.destination.latitude;
    final defaultLng = pickup?.lng ?? widget.destination.longitude;
    final sessionPassengerName = context.select<SessionBloc, String>(
      (bloc) => switch (bloc.state) {
        AuthenticatedSession(:final passengerName) => passengerName,
        _ => '',
      },
    );
    final profilePassengerName = context.select<ProfileCubit, String>(
      (cubit) => cubit.state.name.trim(),
    );
    final passengerName = profilePassengerName.isNotEmpty
        ? profilePassengerName
        : sessionPassengerName;

    return MultiBlocListener(
      listeners: [
        BlocListener<SessionBloc, SessionState>(
          listenWhen: (previous, current) =>
              (previous is AuthenticatedSession) !=
              (current is AuthenticatedSession),
          listener: (context, state) {
            unawaited(_initializeTripDetails());
            if (state is AuthenticatedSession) {
              unawaited(
                BlocProvider.of<ProfileCubit>(context)
                    .loadProfile(refreshRemote: true),
              );
            }
          },
        ),
        BlocListener<FareEstimateCubit, FareEstimateState>(
          bloc: _fareEstimateCubit,
          listener: (context, state) {
            switch (state) {
              case FareEstimateInitial():
                break;
              case FareEstimateLoading():
                setState(() {
                  _isLoadingFare = _fareResult == null;
                  _isRefreshingFare = _fareResult != null;
                  _fareError = null;
                  _customFareError = null;
                });
              case FareEstimateLoaded(value: final fareResult):
                setState(() {
                  _customFareController.text = refreshedOfferText(
                    currentText: _customFareController.text,
                    previousMinimum: _fareResult?.totalFare,
                    refreshedMinimum: fareResult.totalFare,
                  );
                  _fareResult = fareResult;
                  _isLoadingFare = false;
                  _isRefreshingFare = false;
                  _fareError = null;
                  _customFareError = null;
                });
              case FareEstimateFailure(message: final message):
                setState(() {
                  _isLoadingFare = false;
                  _isRefreshingFare = false;
                  _fareError = message;
                  _fareResult = null;
                  _customFareController.clear();
                });
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: context.colorScheme.surface,
        body: MapStage(
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  color: context.colorScheme.surfaceContainerHighest,
                  child: SizedBox.expand(
                    child: _buildMapView(defaultLat, defaultLng),
                  ),
                ),
              ),

              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppLayout.pagePadding,
                    vertical: 8,
                  ),
                  child: AppMapBackButton(
                    onPressed: () => context.popOrGoRoute(const HomeRoute()),
                  ),
                ),
              ),

              Align(
                alignment: Alignment.bottomCenter,
                child: RouteMapPanel(
                  key: _panelKey,
                  onResized: _routeFitter.onPanelResized,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final isWide = constraints.maxWidth > 600.0;
                      return SizedBox(
                        width: isWide ? 600.0 : constraints.maxWidth,
                        child: RideOptionsPanel(
                          passengerName: passengerName,
                          requiresSignIn: requiresSignIn,
                          isRefreshingFare: _isRefreshingFare,
                          pickupLabel: _pickupLabel,
                          destinationName: widget.destination.name,
                          destinationAddress: widget.destination.fullAddress,
                          fareResult: _fareResult,
                          customFareController: _customFareController,
                          customFareError: _customFareError,
                          isLoadingFare: _isLoadingFare,
                          fareError: _fareError,
                          onRetryFare: _fareError == destinationAtPickupMessage
                              ? null
                              : _retryFareCalculation,
                          onCustomFareChanged: _onCustomFareChanged,
                          notesController: _notesController,
                          onNotesChanged: _onNotesChanged,
                          selectedTipAmount: _selectedTipAmount,
                          onTipSelected: _onTipSelected,
                          selectedDiscount: _fareDiscount,
                          onDiscountSelected: _onDiscountSelected,
                          passengerCount: _passengerCount,
                          onPassengerCountChanged: _onPassengerCountChanged,
                          totalFare: _totalFare,
                          onPageBackPressed: () =>
                              context.popOrGoRoute(const HomeRoute()),
                          onBookPressed: () => unawaited(_handleBookPressed()),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
