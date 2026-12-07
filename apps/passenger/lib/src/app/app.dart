import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart' show GoRouter;
import 'package:go_router_modular/go_router_modular.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/app/passenger_realtime_lifecycle.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_cubit.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking_draft/booking_draft_cubit.dart';
import 'package:skeletonizer/skeletonizer.dart';

class App extends StatefulWidget {
  const App({super.key, required this.dependencies, this.router});

  final AppDependencies dependencies;
  final GoRouter? router;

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

  @override
  Widget build(BuildContext context) {
    final dependencies = widget.dependencies;
    return AppDependenciesScope(
      dependencies: dependencies,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<SessionBloc>.value(value: _sessionBloc),
          BlocProvider<LocationAccessCubit>.value(value: _locationAccessCubit),
          BlocProvider<BookingDraftCubit>.value(
            value: dependencies.bookingDraftCubit,
          ),
          BlocProvider<TrackDriverCubit>(
            create: (_) => TrackDriverCubit(
              repository: dependencies.activeRide.trackRepository,
              sessionService: dependencies.sessionStore,
              lifecycleCoordinator: _lifecycleCoordinator,
              backgroundTelemetryService: dependencies.backgroundTelemetry,
            ),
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
                      BlocProvider.of<TrackDriverCubit>(context)
                          .resetTracking(),
                    );
                    dependencies.clearUserStateForSignOut();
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
            // Keep legacy Material Theme/Localizations available to dependencies
            // (go_router 17, which go_router_modular still requires, and
            // go_transitions) until they adopt package:material_ui.
            // ignore: deprecated_member_use
            return MaterialUiCompatibilityBridge(
              child: AppNetworkStatusHost(
                coordinator: dependencies.networkAvailability,
                child: content,
              ),
            );
          },
        ),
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
    final dependencies = widget.dependencies;
    _router = widget.router ?? Modular.routerConfig;
    _showLocationOverlay = _isPassengerRoute;
    _router.routerDelegate.addListener(_onRouteChanged);
    _sessionBloc = dependencies.sessionBloc..add(const SessionStarted());
    _locationAccessCubit = dependencies.locationAccessCubit;
    _lifecycleCoordinator = dependencies.lifecycleCoordinator;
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
      client: dependencies.realtimeClient,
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
