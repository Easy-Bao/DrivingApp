import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/core/session/session_state_reset.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/telemetry/background_telemetry.dart';
import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/ride_flow/ride_flow_cubit.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';

class const App({super.key}) extends StatefulWidget {
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  late final LocationAccessCubit _locationAccessCubit;
  late final AppLifecycleCoordinator _lifecycleCoordinator;
  late final RideFlowCubit _rideFlowCubit;
  void Function()? _removeRideFlowReset;
  NetworkAvailabilityCoordinator? _networkAvailability;
  bool _locationMonitoringRequested = false;

  /// Mirrors the current route. The router does not rebuild the app builder
  /// on navigation, so the overlay reads this value and route changes update
  /// it with setState.
  bool _showLocationOverlay = false;

  @override
  void initState() {
    super.initState();
    _locationAccessCubit = Modular.get<LocationAccessCubit>();
    _lifecycleCoordinator = Modular.get<AppLifecycleCoordinator>();
    _rideFlowCubit = RideFlowCubit(
      rideRepository: Modular.get<RideRepository>(),
      sessionService: Modular.get<SessionStore>(),
    );
    try {
      _removeRideFlowReset = Modular.get<SessionStateReset>().add(
        _rideFlowCubit.reset,
      );
    } catch (_) {
      // Tests that mount App without full dependency registration may omit
      // the session reset helper.
    }
    try {
      _networkAvailability = Modular.get<NetworkAvailabilityCoordinator>();
    } catch (_) {
      // Tests that mount App without full dependency registration may omit
      // the global network availability coordinator.
    }
    WidgetsBinding.instance.addObserver(this);
    _showLocationOverlay = _requiresLocationAccess;
    Modular.routerConfig.routerDelegate.addListener(_onRouteChanged);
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
    Modular.routerConfig.routerDelegate.removeListener(_onRouteChanged);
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
    // The router notifies while it is still building the new route; update
    // the overlay on the next frame instead of during that build.
    WidgetsBinding.instance.scheduleFrameCallback((_) {
      if (!mounted) return;
      final enabled = _requiresLocationAccess;
      if (_showLocationOverlay == enabled) return;
      setState(() => _showLocationOverlay = enabled);
    });
  }

  Future<void> _setBackgroundTelemetryVisibility(bool isVisible) async {
    try {
      await Modular.get<BackgroundTelemetry>().setAppVisible(isVisible);
    } catch (_) {
      // The application can reach its first frame before service bindings are
      // ready. A later lifecycle event or service configuration will sync it.
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LocationAccessCubit>.value(value: _locationAccessCubit),
        BlocProvider<RideFlowCubit>.value(value: _rideFlowCubit),
      ],
      child: MaterialApp.router(
        routerConfig: Modular.routerConfig,
        theme: AppTheme.main,
        debugShowCheckedModeBanner: false,
        title: 'EasyRide Driver',
        builder: (context, child) {
          final content = LocationAccessOverlayScope(
            enabled: _showLocationOverlay,
            child: child ?? const SizedBox.shrink(),
          );
          final networkAvailability = _networkAvailability;
          // Keep legacy Material Theme/Localizations available to dependencies
          // (such as go_router 17, go_transitions, skeletonizer, and fl_chart)
          // until they adopt package:material_ui.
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
    Modular.routerConfig.routerDelegate.currentConfiguration.uri.path,
  );
}

/// Signed-in driver screens need location access; sign-in and the settings
/// pages, such as the legal pages and account deletion, must stay usable
/// without it.
bool driverRouteRequiresLocationAccess(String path) {
  return path.startsWith(AppRoutes.driverModulePath) &&
      !path.contains('/${SettingsRoutes.pathPrefix}');
}
