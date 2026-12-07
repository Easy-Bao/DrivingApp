import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/ride_flow/ride_flow_cubit.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
// ignore: depend_on_referenced_packages
import 'package:go_router/go_router.dart' show GoRouter;
import 'package:go_router_modular/go_router_modular.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const App({super.key, required this.dependencies, this.router})
    extends StatefulWidget {
  final AppDependencies dependencies;
  final GoRouter? router;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  late final GoRouter _router;
  late final LocationAccessCubit _locationAccessCubit;
  late final AppLifecycleCoordinator _lifecycleCoordinator;
  late final RideFlowCubit _rideFlowCubit;
  void Function()? _removeRideFlowReset;
  bool _locationMonitoringRequested = false;
  bool _showLocationOverlay = false;

  @override
  void initState() {
    super.initState();
    final dependencies = widget.dependencies;
    _router = widget.router ?? Modular.routerConfig;
    _locationAccessCubit = dependencies.locationAccessCubit;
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
    });
  }

  @override
  void dispose() {
    _removeRideFlowReset?.call();
    unawaited(_rideFlowCubit.close());
    unawaited(_setBackgroundTelemetryVisibility(false));
    _router.routerDelegate.removeListener(_onRouteChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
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
        ],
        child: MaterialApp.router(
          routerConfig: _router,
          theme: AppTheme.main,
          debugShowCheckedModeBanner: false,
          title: 'EasyRide Driver',
          builder: (context, child) {
            final content = LocationAccessOverlayScope(
              enabled: _showLocationOverlay,
              child: SkeletonizerConfig(
                // Match loading placeholders to the app theme rather than the
                // device brightness.
                data: SkeletonizerConfigData(
                  brightness: Theme.of(context).brightness,
                ),
                child: child ?? const SizedBox.shrink(),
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

  bool get _requiresLocationAccess => driverRouteRequiresLocationAccess(
    _router.routerDelegate.currentConfiguration.uri.path,
  );
}

bool driverRouteRequiresLocationAccess(String path) {
  return path.startsWith(AppRoutes.driverModulePath) &&
      !path.contains('/${SettingsRoutes.pathPrefix}');
}
