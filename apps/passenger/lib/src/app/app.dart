import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart' show GoRouter;
import 'package:go_router_modular/go_router_modular.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/app/passenger_realtime_lifecycle.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/telemetry/background_telemetry.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_cubit.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking_draft/booking_draft_cubit.dart';
import 'package:passenger/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:skeletonizer/skeletonizer.dart';

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  late final GoRouter _router;
  late final SessionBloc _sessionBloc;
  late final LocationAccessCubit _locationAccessCubit;
  late final AppLifecycleCoordinator _lifecycleCoordinator;
  late final PassengerRealtimeLifecycle _realtimeLifecycle;
  late bool _showLocationOverlay;
  NetworkAvailabilityCoordinator? _networkAvailability;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SessionBloc>.value(value: _sessionBloc),
        BlocProvider<LocationAccessCubit>.value(value: _locationAccessCubit),
        BlocProvider<BookingDraftCubit>.value(
          value: Modular.get<BookingDraftCubit>(),
        ),
        BlocProvider<TrackDriverCubit>(
          create: (_) {
            return TrackDriverCubit(
              repository: Modular.get<TrackRepository>(),
              sessionService: Modular.get<SessionStore>(),
              lifecycleCoordinator: _lifecycleCoordinator,
              backgroundTelemetryService: Modular.get<BackgroundTelemetry>(),
            );
          },
        ),
      ],
      child: MaterialApp.router(
        routerConfig: _router,
        theme: AppTheme.main,
        debugShowCheckedModeBanner: false,
        title: 'EasyRide Passenger',
        builder: (context, child) {
          final content = MultiBlocListener(
            listeners: [
              BlocListener<SessionBloc, SessionState>(
                listenWhen: (_, current) =>
                    current is GuestSession || current is SessionFailure,
                listener: (context, _) {
                  MapProvider.clearLookupCaches();
                  BlocProvider.of<BookingDraftCubit>(context).clear();
                  unawaited(
                    BlocProvider.of<TrackDriverCubit>(context).resetTracking(),
                  );
                  try {
                    Modular.get<BookingBloc>().add(
                      const ClearBookingForSignOutEvent(),
                    );
                  } catch (_) {}
                  try {
                    Modular.get<ProfileRepository>().clearCachedProfile();
                  } catch (_) {}
                  try {
                    Modular.get<ProfileCubit>().reset();
                  } catch (_) {}
                  try {
                    unawaited(
                      Modular.get<BackgroundTelemetry>().stopRideTelemetry(),
                    );
                  } catch (_) {}
                },
              ),
            ],
            child: LocationAccessOverlayScope(
              enabled: _showLocationOverlay,
              child: SkeletonizerConfig(
                // Match loading placeholders to the app theme rather than the
                // device brightness.
                data: SkeletonizerConfigData(
                  brightness: Theme.of(context).brightness,
                ),
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          );
          final networkAvailability = _networkAvailability;
          // Keep legacy Material Theme/Localizations available to dependencies
          // (go_router 17, which go_router_modular still requires, and
          // go_transitions) until they adopt package:material_ui.
          // ignore: deprecated_member_use
          return MaterialUiCompatibilityBridge(
            child: networkAvailability == null
                ? content
                : AppNetworkStatusHost(
                    coordinator: networkAvailability,
                    child: content,
                  ),
          );
        },
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleCoordinator.update(
      isForeground: state == AppLifecycleState.resumed,
    );
    if (state == .resumed) {
      MapProvider.clearLookupCaches();
      unawaited(_locationAccessCubit.refresh());
    }
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_onRouteChanged);
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_realtimeLifecycle.dispose());
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _router = Modular.routerConfig;
    _showLocationOverlay = _isPassengerRoute;
    _router.routerDelegate.addListener(_onRouteChanged);
    _sessionBloc = Modular.get<SessionBloc>()..add(const SessionStarted());
    _locationAccessCubit = Modular.get<LocationAccessCubit>();
    _lifecycleCoordinator = Modular.get<AppLifecycleCoordinator>();
    try {
      _networkAvailability = Modular.get<NetworkAvailabilityCoordinator>();
    } catch (_) {}
    WidgetsBinding.instance.addObserver(this);
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    if (lifecycleState != null) {
      _lifecycleCoordinator.update(
        isForeground: lifecycleState == AppLifecycleState.resumed,
      );
    }
    _realtimeLifecycle = PassengerRealtimeLifecycle(
      sessionBloc: _sessionBloc,
      lifecycleCoordinator: _lifecycleCoordinator,
      client: Modular.get<RealtimeWebSocketClient>(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_locationAccessCubit.start());
    });
  }

  bool get _isPassengerRoute {
    final delegate = _router.routerDelegate;
    return delegate.currentConfiguration.isNotEmpty &&
        delegate.state.uri.path.startsWith(AppRoutes.passengerModulePath);
  }

  void _onRouteChanged() {
    if (_showLocationOverlay == _isPassengerRoute) return;
    WidgetsBinding.instance.scheduleFrameCallback((_) {
      if (!mounted) return;
      final enabled = _isPassengerRoute;
      if (_showLocationOverlay == enabled) return;
      setState(() => _showLocationOverlay = enabled);
    });
  }
}
