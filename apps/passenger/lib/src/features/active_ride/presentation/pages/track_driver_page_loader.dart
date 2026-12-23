import 'dart:async';

import 'package:chat/chat.dart';
import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/active_ride/presentation/pages/track_driver_page.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/ride_history/ride_history_routes.dart';

class TrackDriverPageLoader extends StatefulWidget {
  const TrackDriverPageLoader({
    super.key,
    required this.trackRepository,
    required this.driverProfileRepository,
    required this.chatRepositoryFactory,
    required this.sessionService,
    required this.lifecycleCoordinator,
    required this.onRideTerminated,
    this.rideId,
    this.realtimeClient,
  });

  final TrackRepository trackRepository;
  final DriverProfileRepository driverProfileRepository;
  final ChatRepositoryFactory chatRepositoryFactory;
  final SessionStore sessionService;
  final AppLifecycleCoordinator lifecycleCoordinator;
  final VoidCallback onRideTerminated;
  final String? rideId;
  final RealtimeWebSocketClient? realtimeClient;

  @override
  State<TrackDriverPageLoader> createState() => _TrackDriverPageLoaderState();
}

class _TrackDriverPageLoaderState extends State<TrackDriverPageLoader> {
  bool _isLoading = true;
  bool _hasEnded = false;
  RideSnapshot? _ride;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    unawaited(_restoreRide());
  }

  Future<void> _restoreRide() async {
    final requestedRideId = widget.rideId?.trim();
    final activeRideId = requestedRideId == null || requestedRideId.isEmpty
        ? await widget.sessionService.readActiveRideId()
        : requestedRideId;
    if (activeRideId == null || activeRideId.trim().isEmpty) {
      if (mounted) {
        setState(() {
          _errorMessage = null;
          _isLoading = false;
        });
      }
      return;
    }

    final result = await widget.trackRepository.fetchRideResult(
      activeRideId.trim(),
    );
    if (!mounted) return;

    result.fold(
      (failure) {
        if (mounted) {
          setState(() {
            _errorMessage = ErrorHandler.getErrorMessage(failure);
            _isLoading = false;
          });
        }
      },
      (snapshot) {
        if (mounted) {
          if (snapshot.isTerminal) {
            unawaited(widget.sessionService.saveActiveRideId(''));
            _leaveEndedRide(snapshot);
          } else {
            setState(() {
              _ride = snapshot;
              _errorMessage = null;
              _isLoading = false;
            });
          }
        }
      },
    );
  }

  // A trip that ended while the app was closed goes to its receipt and
  // rating, or home when it was canceled, rather than an error.
  void _leaveEndedRide(RideSnapshot snapshot) {
    widget.onRideTerminated();
    if (RideStatus.fromString(snapshot.status) == RideStatus.completed) {
      TripCompletionRoute($extra: TripCompletionRouteExtra(ride: snapshot))
          .pushReplacement(context);
      return;
    }
    setState(() => _hasEnded = true);
    unawaited(_returnHomeAfterCancel(snapshot.vehicleType));
  }

  Future<void> _returnHomeAfterCancel(String? vehicleType) async {
    await showAppConfirmDialog(
      context,
      title: 'Trip cancelled',
      message: 'This trip was cancelled. You can book another ride from home.',
      confirmLabel: 'Back to home',
      confirmButtonKey: const ValueKey<String>('passenger-trip-ended-home'),
      picture: AppVehiclePicture.cancelled(vehicleType, size: 80),
      tone: AppConfirmDialogTone.warning,
      barrierDismissible: false,
    );
    if (mounted) const HomeRoute().go(context);
  }

  @override
  Widget build(BuildContext context) {
    if (_hasEnded) return const Scaffold();
    if (_isLoading) {
      return Scaffold(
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
          child: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator.adaptive(),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Loading trip…',
                  style: context.textStyles.bodyMedium?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final ride = _ride;
    if (ride == null) {
      return Scaffold(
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
        body: AppRetryErrorView(
          illustration: AppIllustration.offline,
          title: 'Unable to load trip',
          message: _errorMessage ?? 'No active trip.',
          onRetry: () {
            setState(() {
              _errorMessage = null;
              _isLoading = true;
            });
            unawaited(_restoreRide());
          },
          secondaryAction: TextButton(
            onPressed: () => const HomeRoute().go(context),
            child: const Text('Go to home'),
          ),
        ),
      );
    }

    return TrackDriverPage(
      ride: ride,
      trackRepository: widget.trackRepository,
      driverProfileRepository: widget.driverProfileRepository,
      chatRepositoryFactory: widget.chatRepositoryFactory,
      sessionService: widget.sessionService,
      lifecycleCoordinator: widget.lifecycleCoordinator,
      onRideTerminated: widget.onRideTerminated,
      realtimeClient: widget.realtimeClient,
    );
  }
}
