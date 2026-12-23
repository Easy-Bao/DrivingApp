import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:driver/src/core/config/env_config.dart';
import 'package:driver/src/core/session/session_refresh_lock.dart';
import 'package:driver/src/core/session/session_state_reset.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/telemetry/background_telemetry.dart';
import 'package:driver/src/core/telemetry/location_spool.dart';
import 'package:driver/src/features/active_ride/active_ride_dependencies.dart';
import 'package:driver/src/features/active_ride/data/datasources/ride_counterparty_remote_data_source.dart';
import 'package:driver/src/features/active_ride/data/datasources/ride_remote_data_source.dart';
import 'package:driver/src/features/active_ride/data/datasources/telemetry_remote_data_source.dart';
import 'package:driver/src/features/active_ride/data/repositories/ride_repository_impl.dart';
import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/active_ride/domain/services/ride_completion_handler.dart';
import 'package:driver/src/features/auth/auth_dependencies.dart';
import 'package:driver/src/features/auth/domain/services/logout_coordinator.dart';
import 'package:driver/src/features/chat/chat_dependencies.dart';
import 'package:driver/src/features/credits/credits_dependencies.dart';
import 'package:driver/src/features/dashboard/dashboard_dependencies.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:driver/src/features/earnings/earnings_dependencies.dart';
import 'package:driver/src/features/notifications/notifications_dependencies.dart';
import 'package:driver/src/features/performance/performance_dependencies.dart';
import 'package:driver/src/features/profile/profile_dependencies.dart';
import 'package:driver/src/features/ride_history/ride_history_dependencies.dart';
import 'package:driver/src/features/settings/settings_dependencies.dart';
import 'package:driver/src/features/welcome/welcome_dependencies.dart';
import 'package:flutter/foundation.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_dio/sentry_dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class AppDependencies {
  AppDependencies({
    required this.preferences,
    SessionStore? sessionStore,
    AppLifecycleCoordinator? lifecycleCoordinator,
    NetworkAvailabilityCoordinator? networkAvailability,
    LocationAccessRepository? locationAccessRepository,
    LocationAccessCubit? locationAccessCubit,
    RealtimeWebSocketClient? realtimeClient,
    BackgroundTelemetry? backgroundTelemetry,
    LocationSpool? locationSpool,
    Dio? dio,
    TabNavigationCoordinator? tabNavigationCoordinator,
    this.onSessionExpiredRedirect,
  }) : sessionStore = sessionStore ?? SessionStore(preferences: preferences),
       lifecycleCoordinator = lifecycleCoordinator ?? AppLifecycleCoordinator(),
       networkAvailability =
           networkAvailability ?? NetworkAvailabilityCoordinator(),
       _locationAccessRepositoryOverride = locationAccessRepository,
       _locationAccessCubitOverride = locationAccessCubit,
       _realtimeClientOverride = realtimeClient,
       _backgroundTelemetryOverride = backgroundTelemetry,
       locationSpool = locationSpool ?? LocationSpool(),
       _dioOverride = dio,
       tabNavigationCoordinator =
           tabNavigationCoordinator ?? TabNavigationCoordinator();

  final SharedPreferences preferences;
  final SessionStore sessionStore;
  final AppLifecycleCoordinator lifecycleCoordinator;
  final NetworkAvailabilityCoordinator networkAvailability;
  final LocationSpool locationSpool;
  final TabNavigationCoordinator tabNavigationCoordinator;
  VoidCallback? onSessionExpiredRedirect;

  final LocationAccessRepository? _locationAccessRepositoryOverride;
  final LocationAccessCubit? _locationAccessCubitOverride;
  final RealtimeWebSocketClient? _realtimeClientOverride;
  final BackgroundTelemetry? _backgroundTelemetryOverride;
  final Dio? _dioOverride;

  late final LocationAccessRepository locationAccessRepository =
      _locationAccessRepositoryOverride ?? DeviceLocationAccessRepository();

  late final LocationAccessCubit locationAccessCubit =
      _locationAccessCubitOverride ??
      LocationAccessCubit(repository: locationAccessRepository);

  late final RefreshableTokenProvider tokenProvider =
      _createRefreshableTokenProvider();

  BackgroundTelemetry? _backgroundTelemetry;

  BackgroundTelemetry get backgroundTelemetry => _backgroundTelemetry ??=
      _backgroundTelemetryOverride ??
      BackgroundTelemetry(
        apiBaseUri: EnvConfig.apiBaseUri,
        lifecycleCoordinator: lifecycleCoordinator,
        enabled: EnvConfig.backgroundTelemetryEnabled,
      );

  RealtimeWebSocketClient? _realtimeClient;

  RealtimeWebSocketClient get realtimeClient => _realtimeClient ??=
      _realtimeClientOverride ??
      RealtimeWebSocketClient(
        uri: EnvConfig.webSocketBaseUri.replace(path: '/api/v1/realtime/ws'),
        tokenProvider: tokenProvider.getToken,
        refreshToken: tokenProvider.refreshAccessToken,
        networkAvailability: networkAvailability,
      );

  late final Dio dio =
      _dioOverride ??
      ApiClientFactory.create(
        baseUrl: EnvConfig.apiBaseUri,
        sessionStore: sessionStore,
        networkAvailability: networkAvailability,
        tokenProvider: tokenProvider,
        enableMetrics: kDebugMode || kProfileMode,
        enableDebugLogging: kDebugMode,
        configureDio: (client) => client.addSentry(),
      );

  late final RideRemoteDataSource rideRemoteDataSource =
      RideRemoteDataSourceImpl(dio);

  late final RideCounterpartyRemoteDataSource rideCounterpartyRemoteDataSource =
      RideCounterpartyRemoteDataSourceImpl(dio);

  late final TelemetryRemoteDataSource telemetryRemoteDataSource =
      TelemetryRemoteDataSourceImpl(dio);

  late final RideRepository rideRepository = RideRepositoryImpl(
    rideDataSource: rideRemoteDataSource,
    counterpartyDataSource: rideCounterpartyRemoteDataSource,
    telemetryDataSource: telemetryRemoteDataSource,
    locationSpool: locationSpool,
  );

  late final SessionStateReset sessionStateReset = SessionStateReset([
    MapProvider.clearLookupCaches,
    dashboard.resetForSignOut,
    profile.resetForSignOut,
  ]);

  late final WelcomeDependencies welcome = WelcomeDependencies(
    preferences: preferences,
  );

  late final AuthDependencies auth = AuthDependencies(
    dio: () => dio,
    sessionStore: sessionStore,
    tokenProvider: () => tokenProvider,
    onSignedIn: () => unawaited(pushRegistrar.register()),
  );

  late final PushMessaging _pushMessaging = FirebasePushMessaging();

  late final PushDeviceRegistrar pushRegistrar = PushDeviceRegistrar(
    dio: () => dio,
    messaging: _pushMessaging,
  );

  late final PushOpenHandler pushOpenHandler = PushOpenHandler(
    messaging: _pushMessaging,
  );

  late final ForegroundPushPresenter pushPresenter = ForegroundPushPresenter(
    messaging: _pushMessaging,
    notifications: PluginLocalNotifications(
      androidIcon: '@drawable/ic_notification',
      accentColor: AppPalette.obsidian,
    ),
  );

  late final ActiveRideDependencies activeRide = ActiveRideDependencies(
    rideRepository: () => rideRepository,
    readVehicleType: sessionStore.readVehicleType,
  );

  late final ChatDependencies chat = ChatDependencies(
    dio: () => dio,
    tokenProvider: () => tokenProvider,
    networkAvailability: networkAvailability,
  );

  late final EarningsDependencies earnings = EarningsDependencies(
    dio: () => dio,
    sessionStore: sessionStore,
  );

  late final CreditsDependencies credits = CreditsDependencies(dio: () => dio);

  late final PerformanceDependencies performance = PerformanceDependencies(
    dio: () => dio,
    sessionStore: sessionStore,
  );

  late final RideHistoryDependencies rideHistory = RideHistoryDependencies(
    dio: () => dio,
    sessionStore: sessionStore,
  );

  late final DashboardDependencies dashboard = DashboardDependencies(
    dio: () => dio,
    performanceRepository: () => performance.repository,
    rideHistoryRepository: () => rideHistory.repository,
    rideRepository: () => rideRepository,
    sessionStore: sessionStore,
    backgroundTelemetry: () => backgroundTelemetry,
  );

  late final ProfileDependencies profile = ProfileDependencies(
    dio: () => dio,
    sessionStore: sessionStore,
  );

  late final NotificationsDependencies notifications =
      NotificationsDependencies(dio: () => dio);

  late final SettingsDependencies settings = SettingsDependencies(
    dio: () => dio,
    sessionStore: sessionStore,
  );

  late final RideCompletionHandler rideCompletionHandler =
      _DashboardRideCompletionHandler(dashboardCubit: dashboard.dashboardCubit);

  late final LogoutCoordinator logoutCoordinator = LogoutCoordinator(
    forceOffline: () async {
      final position = LocationService.lastPosition;
      await dashboard.dashboardCubit.forceOffline(
        lat: position?.latitude ?? 0,
        lng: position?.longitude ?? 0,
      );
    },
    stopTelemetry: () => backgroundTelemetry.stop(),
    disconnectRealtime: () => realtimeClient.stop(),
    clearLocationSpool: locationSpool.clear,
    unregisterPush: pushRegistrar.unregister,
    revokeSession: () async => RemoteSessionRevoker(
      Dio(BaseOptions(baseUrl: EnvConfig.apiBaseUri.toString())),
    ).revoke(await sessionStore.readRefreshToken()),
    resetSessionState: sessionStateReset.run,
    clearSession: sessionStore.clearSession,
  );

  RefreshableTokenProvider _createRefreshableTokenProvider() {
    final provider = RefreshableTokenProvider(
      readAccessToken: sessionStore.readToken,
      readRefreshToken: sessionStore.readRefreshToken,
      saveAccessToken: sessionStore.saveToken,
      saveRefreshToken: sessionStore.saveRefreshToken,
      clearSession: sessionStore.clearSession,
      hasActiveMission: () async {
        final activeRideId = await sessionStore.readActiveRideId();
        return activeRideId != null && activeRideId.trim().isNotEmpty;
      },
      refreshClient: Dio(
        BaseOptions(
          baseUrl: EnvConfig.apiBaseUri.toString(),
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 15),
        ),
      ),
      onSessionExpired: _handleSessionExpired,
      refreshLock: driverSessionRefreshLock(),
    );
    sessionStore.onActiveRideCleared = provider.flushDeferredExpiry;
    return provider;
  }

  Future<void> _handleSessionExpired() async {
    try {
      final activeRideId = await sessionStore.readActiveRideId();
      if (activeRideId != null && activeRideId.trim().isNotEmpty) {
        return;
      }
    } catch (_) {}

    await Future.wait<void>([
      _runCleanupStep(() => backgroundTelemetry.stop()),
      _runCleanupStep(() => realtimeClient.stop()),
      _runCleanupStep(locationSpool.clear),
    ]);
    await _runCleanupStep(sessionStateReset.run);

    onSessionExpiredRedirect?.call();
  }
}

final class AppDependenciesScope extends InheritedWidget {
  const AppDependenciesScope({
    super.key,
    required this.dependencies,
    required super.child,
  });

  final AppDependencies dependencies;

  static AppDependencies read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppDependenciesScope>();
    assert(
      scope != null,
      'No AppDependenciesScope found in context. Wrap MaterialApp.router with '
      'AppDependenciesScope.',
    );
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(AppDependenciesScope oldWidget) =>
      !identical(dependencies, oldWidget.dependencies);
}

extension AppDependenciesContext on BuildContext {
  AppDependencies get dependencies => AppDependenciesScope.read(this);
}

final class _DashboardRideCompletionHandler implements RideCompletionHandler {
  const _DashboardRideCompletionHandler({required this.dashboardCubit});

  final DashboardCubit dashboardCubit;

  @override
  Future<void> afterRideCompleted({required String rideId}) async {
    dashboardCubit.removeActiveRide(rideId);
    if (dashboardCubit.state.isOnline) {
      final position =
          LocationService.lastPosition ??
          await LocationService.getCurrentPosition();
      if (position != null) {
        await dashboardCubit.refreshOnlinePresence(
          lat: position.latitude,
          lng: position.longitude,
        );
      }
      await dashboardCubit.loadDispatchSnapshot(silent: true, force: true);
    }
    await dashboardCubit.loadStats();
  }
}

Future<void> _runCleanupStep(Future<void> Function() step) async {
  try {
    await step();
  } catch (_) {}
}
