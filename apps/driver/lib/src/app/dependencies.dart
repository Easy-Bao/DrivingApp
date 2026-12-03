import 'dart:async';

import 'package:dio/dio.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/app/router.dart';
import 'package:driver/src/core/config/env_config.dart';
import 'package:driver/src/core/session/session_refresh_lock.dart';
import 'package:driver/src/core/session/session_state_reset.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/telemetry/background_telemetry.dart';
import 'package:driver/src/core/telemetry/location_spool.dart';
import 'package:driver/src/features/active_ride/data/datasources/ride_counterparty_remote_data_source.dart';
import 'package:driver/src/features/active_ride/data/datasources/ride_remote_data_source.dart';
import 'package:driver/src/features/active_ride/data/datasources/telemetry_remote_data_source.dart';
import 'package:driver/src/features/active_ride/data/repositories/ride_repository_impl.dart';
import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/auth/auth_module.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:flutter/foundation.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:maps/maps.dart';
import 'package:sentry_dio/sentry_dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppDependencies extends Module {
  AppDependencies({required this.preferences, SessionStore? sessionService})
    : _sessionService =
          sessionService ?? SessionStore(preferences: preferences);

  final SharedPreferences preferences;
  final SessionStore _sessionService;

  @override
  void binds(Injector i) {
    i
      ..addSingleton<SharedPreferences>((i) => preferences)
      ..addLazySingleton<AppLifecycleCoordinator>(
        (_) => AppLifecycleCoordinator(),
      )
      ..addLazySingleton<NetworkAvailabilityCoordinator>(
        (_) => NetworkAvailabilityCoordinator(),
      )
      ..addLazySingleton<LocationAccessRepository>(
        (_) => DeviceLocationAccessRepository(),
      )
      ..addLazySingleton<LocationAccessCubit>(
        (i) =>
            LocationAccessCubit(repository: i.get<LocationAccessRepository>()),
      )
      ..addLazySingleton<SessionStore>((i) => _sessionService)
      ..addLazySingleton<RefreshableTokenProvider>((i) {
        final session = i.get<SessionStore>();
        late final RefreshableTokenProvider provider;
        provider = RefreshableTokenProvider(
          readAccessToken: session.readToken,
          readRefreshToken: session.readRefreshToken,
          saveAccessToken: session.saveToken,
          saveRefreshToken: session.saveRefreshToken,
          clearSession: session.clearSession,
          hasActiveMission: () async {
            final activeRideId = await session.readActiveRideId();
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
          onSessionExpired: () => _handleSessionExpired(i, session),
          refreshLock: driverSessionRefreshLock(),
        );
        session.onActiveRideCleared = provider.flushDeferredExpiry;
        return provider;
      })
      ..addLazySingleton<BackgroundTelemetry>(
        (i) => BackgroundTelemetry(
          apiBaseUri: EnvConfig.apiBaseUri,
          lifecycleCoordinator: i.get<AppLifecycleCoordinator>(),
          enabled: EnvConfig.backgroundTelemetryEnabled,
        ),
      )
      ..addLazySingleton<LocationSpool>((_) => LocationSpool())
      ..addLazySingleton<RealtimeWebSocketClient>(
        (i) => RealtimeWebSocketClient(
          uri: EnvConfig.webSocketBaseUri.replace(path: '/api/v1/realtime/ws'),
          tokenProvider: i.get<RefreshableTokenProvider>().getToken,
          refreshToken: i.get<RefreshableTokenProvider>().refreshAccessToken,
          networkAvailability: i.get<NetworkAvailabilityCoordinator>(),
        ),
      )
      ..addLazySingleton<Dio>(
        (i) => ApiClientFactory.create(
          baseUrl: EnvConfig.apiBaseUri,
          sessionStore: i.get<SessionStore>(),
          networkAvailability: i.get<NetworkAvailabilityCoordinator>(),
          tokenProvider: i.get<RefreshableTokenProvider>(),
          enableMetrics: kDebugMode || kProfileMode,
          enableDebugLogging: kDebugMode,
          configureDio: (dio) => dio.addSentry(),
        ),
      )
      // Active ride state spans dashboard and active-ride routes, so its transport
      // remains at application scope while page-specific sources do not.
      ..addLazySingleton<RideRemoteDataSource>(
        (i) => RideRemoteDataSourceImpl(i.get<Dio>()),
      )
      ..addLazySingleton<RideCounterpartyRemoteDataSource>(
        (i) => RideCounterpartyRemoteDataSourceImpl(i.get<Dio>()),
      )
      ..addLazySingleton<TelemetryRemoteDataSource>(
        (i) => TelemetryRemoteDataSourceImpl(i.get<Dio>()),
      )
      ..addLazySingleton<SessionStateReset>(
        (_) => SessionStateReset([
          MapProvider.clearLookupCaches,
          () => Modular.get<DashboardCubit>().resetForSignOut(),
          () => Modular.get<AccountCubit>().reset(),
        ]),
      )
      ..addLazySingleton<RideRepository>(
        (i) => RideRepositoryImpl(
          rideDataSource: i.get<RideRemoteDataSource>(),
          counterpartyDataSource: i.get<RideCounterpartyRemoteDataSource>(),
          telemetryDataSource: i.get<TelemetryRemoteDataSource>(),
          locationSpool: i.get<LocationSpool>(),
        ),
      );
  }

  @override
  List<ModularRoute> get routes => [
    ModuleRoute(AppRoutes.authModulePath, module: AuthModule()),
    ModuleRoute(AppRoutes.driverModulePath, module: AppRouter()),
  ];
}

Future<void> _handleSessionExpired(
  Injector injector,
  SessionStore sessionService,
) async {
  try {
    final activeRideId = await sessionService.readActiveRideId();
    if (activeRideId != null && activeRideId.trim().isNotEmpty) {
      return;
    }
  } catch (_) {}

  await Future.wait<void>([
    _runCleanupStep(() => injector.get<BackgroundTelemetry>().stop()),
    _runCleanupStep(() => injector.get<RealtimeWebSocketClient>().stop()),
    _runCleanupStep(() => injector.get<LocationSpool>().clear()),
  ]);
  await _runCleanupStep(() => injector.get<SessionStateReset>().run());

  final router = Modular.routerConfig;
  if (router.routerDelegate.currentConfiguration.uri.path ==
      AuthRoutes.signinPath) {
    return;
  }
  router.goNamed(AuthRoutes.signin, queryParameters: const {'expired': '1'});
}

Future<void> _runCleanupStep(Future<void> Function() step) async {
  try {
    await step();
  } catch (_) {
    // Cleanup must remain best-effort so forced sign-out still completes even
    // when background services or platform channels are unavailable.
  }
}
