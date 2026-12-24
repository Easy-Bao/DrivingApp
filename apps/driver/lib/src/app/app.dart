import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/launch/launch_splash_overlay.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/ride_flow/ride_flow_cubit.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/chat/chat_routes.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:driver/src/features/notifications/notifications_routes.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/driver_photo_cubit.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:driver/src/features/welcome/presentation/bloc/welcome_cubit.dart';
import 'package:driver/src/features/welcome/presentation/bloc/welcome_state.dart';
import 'package:driver/src/features/welcome/presentation/widgets/welcome_overlay.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const App({
  super.key,
  required this.dependencies,
  required this.router,
  this.launchMark,
  this.signedIn = false,
}) extends StatefulWidget {
  final AppDependencies dependencies;
  final GoRouter router;
  final LottieComposition? launchMark;
  final bool signedIn;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  late final GoRouter _router;
  late final LocationAccessCubit _locationAccessCubit;
  late final AppLifecycleCoordinator _lifecycleCoordinator;
  late final RideFlowCubit _rideFlowCubit;
  late final WelcomeCubit _welcomeCubit;
  late bool _showLaunchSplash;
  void Function()? _removeRideFlowReset;
  bool _locationMonitoringRequested = false;
  bool _showLocationOverlay = false;

  @override
  void initState() {
    super.initState();
    final dependencies = widget.dependencies;
    _router = widget.router;
    _locationAccessCubit = dependencies.locationAccessCubit;
    _welcomeCubit = dependencies.welcome.welcomeCubit;
    _showLaunchSplash = widget.launchMark != null;
    unawaited(_welcomeCubit.sessionResolved(isGuest: !widget.signedIn));
    _lifecycleCoordinator = dependencies.lifecycleCoordinator;
    _rideFlowCubit = RideFlowCubit(
      rideRepository: dependencies.rideRepository,
      sessionService: dependencies.sessionStore,
    );
    _removeRideFlowReset = dependencies.sessionStateReset.add(
      _rideFlowCubit.reset,
    );
    WidgetsBinding.instance.addObserver(this);
    _showLocationOverlay = _requiresLocationAccess;
    _router.routerDelegate.addListener(_onRouteChanged);
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    if (lifecycleState != null) {
      _lifecycleCoordinator.update(
        isForeground: lifecycleState == AppLifecycleState.resumed,
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureLocationMonitoring();
      unawaited(_setBackgroundTelemetryVisibility(true));
      if (widget.signedIn) unawaited(dependencies.pushRegistrar.register());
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
    if (data['type'] != 'chat') return true;
    return !_router.isChatOpen(data['room_id'] ?? '');
  }

  void _openPush(Map<String, String> data) {
    unawaited(_routePush(data));
  }

  Future<void> _routePush(Map<String, String> data) async {
    final driverId =
        (await widget.dependencies.sessionStore.readDriverId())?.trim() ?? '';
    if (!mounted || driverId.isEmpty) return;
    final roomId = data['room_id']?.trim() ?? '';
    switch (data['type']) {
      case 'chat' when roomId.isNotEmpty:
        if (_router.isChatOpen(roomId)) return;
        final route = DriverChatRoute(
          $extra: DriverChatRouteExtra(roomId: roomId, userId: driverId),
        );
        unawaited(_router.push<void>(route.location, extra: route.$extra));
      case 'inbox':
        unawaited(
          _router.push<void>(const DriverNotificationsRoute().location),
        );
      default:
        _router.go(const DashboardRoute().location);
    }
  }

  @override
  void dispose() {
    _removeRideFlowReset?.call();
    unawaited(widget.dependencies.pushOpenHandler.stop());
    unawaited(widget.dependencies.pushPresenter.stop());
    unawaited(_rideFlowCubit.close());
    unawaited(_setBackgroundTelemetryVisibility(false));
    _router.routerDelegate.removeListener(_onRouteChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    if (_welcomeCubit.state is! WelcomeVisible || _showLaunchSplash) {
      return false;
    }
    _welcomeCubit.dismiss();
    return true;
  }

  void _signUpFromWelcome() {
    _welcomeCubit.dismiss();
    unawaited(_router.push<void>(const SignUpRoute().location));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleCoordinator.update(
      isForeground: state == AppLifecycleState.resumed,
    );
    unawaited(
      _setBackgroundTelemetryVisibility(state == AppLifecycleState.resumed),
    );
    if (state == AppLifecycleState.resumed) {
      MapProvider.clearLookupCaches();
      _ensureLocationMonitoring();
      unawaited(_locationAccessCubit.refresh());
    }
  }

  void _onRouteChanged() {
    if (!mounted) return;
    _ensureLocationMonitoring();
    if (_showLocationOverlay == _requiresLocationAccess) return;
    // Defer setState to the next frame; routerDelegate notifies during build.
    WidgetsBinding.instance.scheduleFrameCallback((_) {
      if (!mounted) return;
      final enabled = _requiresLocationAccess;
      if (_showLocationOverlay == enabled) return;
      setState(() => _showLocationOverlay = enabled);
    });
  }

  Future<void> _setBackgroundTelemetryVisibility(bool isVisible) async {
    try {
      await widget.dependencies.backgroundTelemetry.setAppVisible(isVisible);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final dependencies = widget.dependencies;
    return AppDependenciesScope(
      dependencies: dependencies,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<LocationAccessCubit>.value(value: _locationAccessCubit),
          BlocProvider<RideFlowCubit>.value(value: _rideFlowCubit),
          BlocProvider<DriverPhotoCubit>.value(
            value: widget.dependencies.profile.photoCubit,
          ),
        ],
        child: MaterialApp.router(
          routerConfig: _router,
          theme: AppTheme.main,
          debugShowCheckedModeBanner: false,
          title: 'RideCo Driver',
          builder: (context, child) {
            final content = LocationAccessOverlayScope(
              enabled: _showLocationOverlay,
              child: SharedMapHost(
                canWarmUp: !_showLaunchSplash && _showLocationOverlay,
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
                    onDismiss: _welcomeCubit.dismiss,
                    onSignUp: _signUpFromWelcome,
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

  void _ensureLocationMonitoring() {
    if (_locationMonitoringRequested || !_requiresLocationAccess) {
      return;
    }

    _locationMonitoringRequested = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _requiresLocationAccess) {
        unawaited(_locationAccessCubit.start());
      }
    });
  }

  bool get _requiresLocationAccess {
    final delegate = _router.routerDelegate;
    return delegate.currentConfiguration.isNotEmpty &&
        driverRouteRequiresLocationAccess(delegate.state.uri.path);
  }
}

bool driverRouteRequiresLocationAccess(String path) {
  return path.startsWith(AppRoutes.driverModulePath) &&
      !path.contains('/${SettingsRoutes.pathPrefix}') &&
      path != ProfileRoutes.fullVerificationPath &&
      path != ProfileRoutes.fullDocumentsPath;
}
