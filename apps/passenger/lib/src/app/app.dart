import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/launch/launch_splash_overlay.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/app/passenger_realtime_lifecycle.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_cubit.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking_draft/booking_draft_cubit.dart';
import 'package:passenger/src/features/chat/chat_routes.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_photo_repository.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/inbox/inbox_routes.dart';
import 'package:passenger/src/features/welcome/presentation/bloc/welcome_cubit.dart';
import 'package:passenger/src/features/welcome/presentation/bloc/welcome_state.dart';
import 'package:passenger/src/features/welcome/presentation/widgets/welcome_overlay.dart';
import 'package:skeletonizer/skeletonizer.dart';

class App extends StatefulWidget {
  const App({
    super.key,
    required this.dependencies,
    required this.router,
    this.launchMark,
  });

  final AppDependencies dependencies;
  final GoRouter router;
  final LottieComposition? launchMark;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  late final GoRouter _router;
  late final SessionBloc _sessionBloc;
  String? _pushPassengerId;
  late final LocationAccessCubit _locationAccessCubit;
  late final AppLifecycleCoordinator _lifecycleCoordinator;
  late final PassengerRealtimeLifecycle _realtimeLifecycle;
  late final WelcomeCubit _welcomeCubit;
  late final StreamSubscription<SessionState> _sessionSubscription;
  StreamSubscription<WelcomeState>? _welcomeSubscription;
  late bool _showLocationOverlay;
  late bool _showLaunchSplash;

  @override
  Widget build(BuildContext context) {
    final dependencies = widget.dependencies;
    return AppDependenciesScope(
      dependencies: dependencies,
      child: MultiBlocProvider(
        providers: [
          RepositoryProvider<DriverPhotoRepository>(
            create: (_) => dependencies.driverProfile.photos,
          ),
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
          title: 'RideCo Passenger',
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
              child: BlocBuilder<WelcomeCubit, WelcomeState>(
                bloc: _welcomeCubit,
                builder: (context, welcomeState) => LocationAccessOverlayScope(
                  enabled: _showLocationOverlay && welcomeState is WelcomeDone,
                  child: SharedMapHost(
                    canWarmUp:
                        !_showLaunchSplash &&
                        _showLocationOverlay &&
                        welcomeState is WelcomeDone,
                    child: SkeletonizerConfig(
                      // Match loading placeholders to the app theme rather than the
                      // device brightness.
                      data: SkeletonizerConfigData(
                        brightness: Theme.of(context).brightness,
                      ),
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            );
            final launchMark = widget.launchMark;
            return Stack(
              fit: StackFit.expand,
              children: [
                AppNetworkStatusHost(
                  coordinator: dependencies.networkAvailability,
                  child: content,
                ),
                BlocBuilder<WelcomeCubit, WelcomeState>(
                  bloc: _welcomeCubit,
                  builder: (context, welcomeState) => WelcomeOverlay(
                    visible:
                        welcomeState is WelcomeVisible && !_showLaunchSplash,
                    mark: launchMark,
                    onContinue: _welcomeCubit.dismiss,
                    onSignIn: _signInFromWelcome,
                  ),
                ),
                if (_showLaunchSplash && launchMark != null)
                  LaunchSplashOverlay(
                    composition: launchMark,
                    onFinished: () => setState(() => _showLaunchSplash = false),
                  ),
              ],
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
  Future<bool> didPopRoute() async {
    if (_welcomeCubit.state is! WelcomeVisible || _showLaunchSplash) {
      return false;
    }
    _welcomeCubit.dismiss();
    return true;
  }

  @override
  void dispose() {
    unawaited(_sessionSubscription.cancel());
    unawaited(widget.dependencies.pushOpenHandler.stop());
    unawaited(widget.dependencies.pushPresenter.stop());
    unawaited(_welcomeSubscription?.cancel());
    _router.routerDelegate.removeListener(_onRouteChanged);
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_realtimeLifecycle.dispose());
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final dependencies = widget.dependencies;
    _router = widget.router;
    _showLocationOverlay = _isPassengerRoute;
    _router.routerDelegate.addListener(_onRouteChanged);
    _showLaunchSplash = widget.launchMark != null;
    _welcomeCubit = dependencies.welcome.welcomeCubit;
    _sessionBloc = dependencies.sessionBloc..add(const SessionStarted());
    _sessionSubscription = _sessionBloc.stream.listen((state) {
      _syncWelcome(state);
      _syncPush(state);
    });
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
      if (!mounted) return;
      _syncWelcome(_sessionBloc.state);
      _syncPush(_sessionBloc.state);
      _startLocationAfterWelcome();
      unawaited(dependencies.pushOpenHandler.start(_openPush));
      unawaited(
        dependencies.pushPresenter.start(
          onOpened: _openPush,
          shouldShow: _showsWhileOpen,
        ),
      );
    });
  }

  bool _showsWhileOpen(Map<String, String> data) {
    if (_sessionBloc.state is! AuthenticatedSession) return false;
    if (data['type'] != 'chat') return true;
    return !_router.isChatOpen(data['room_id'] ?? '');
  }

  void _syncPush(SessionState state) {
    if (state is SessionLoading) return;
    final passengerId = state is AuthenticatedSession
        ? state.passengerId
        : null;
    if (passengerId == _pushPassengerId) return;
    _pushPassengerId = passengerId;
    if (passengerId != null) {
      unawaited(widget.dependencies.pushRegistrar.register());
    }
  }

  bool get _isFindingDriverOpen =>
      _router.routerDelegate.currentConfiguration.lastOrNull?.matchedLocation ==
      BookingRoutes.fullFindingDriverPath;

  void _openPush(Map<String, String> data) {
    final state = _sessionBloc.state;
    if (!mounted || state is! AuthenticatedSession) return;
    final roomId = data['room_id']?.trim() ?? '';
    switch (data['type']) {
      case 'chat' when roomId.isNotEmpty:
        if (_router.isChatOpen(roomId)) return;
        final route = DriverChatRoute(
          $extra: DriverChatRouteExtra(
            roomId: roomId,
            userId: state.passengerId,
          ),
        );
        unawaited(_router.push<void>(route.location, extra: route.$extra));
      case 'inbox':
        _router.go(const InboxRoute().location);
      case 'driver_found' || 'no_driver' when _isFindingDriverOpen:
        return;
      default:
        _router.go(const HomeRoute().location);
    }
  }

  void _syncWelcome(SessionState state) {
    if (state is SessionLoading) return;
    unawaited(
      _welcomeCubit.sessionResolved(isGuest: state is! AuthenticatedSession),
    );
  }

  void _startLocationAfterWelcome() {
    if (_welcomeCubit.state is WelcomeDone) {
      unawaited(_locationAccessCubit.start());
      return;
    }
    _welcomeSubscription = _welcomeCubit.stream.listen((state) {
      if (state is! WelcomeDone) return;
      unawaited(_welcomeSubscription?.cancel());
      _welcomeSubscription = null;
      unawaited(_locationAccessCubit.start());
    });
  }

  void _signInFromWelcome() {
    _welcomeCubit.dismiss();
    unawaited(_router.push<void>(const SignInRoute().location));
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
