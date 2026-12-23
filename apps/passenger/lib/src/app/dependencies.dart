import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/core/config/env_config.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/telemetry/background_telemetry.dart';
import 'package:passenger/src/features/active_ride/active_ride_dependencies.dart';
import 'package:passenger/src/features/auth/auth_dependencies.dart';
import 'package:passenger/src/features/auth/data/repositories/session_repository_impl.dart';
import 'package:passenger/src/features/auth/domain/repositories/session_repository.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/booking/booking_dependencies.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking_draft/booking_draft_cubit.dart';
import 'package:passenger/src/features/chat/chat_dependencies.dart';
import 'package:passenger/src/features/driver_profile/driver_profile_dependencies.dart';
import 'package:passenger/src/features/home/home_dependencies.dart';
import 'package:passenger/src/features/inbox/inbox_dependencies.dart';
import 'package:passenger/src/features/profile/profile_dependencies.dart';
import 'package:passenger/src/features/ride_history/ride_history_dependencies.dart';
import 'package:passenger/src/features/saved_places/saved_places_dependencies.dart';
import 'package:passenger/src/features/settings/settings_dependencies.dart';
import 'package:passenger/src/features/welcome/welcome_dependencies.dart';
import 'package:sentry_dio/sentry_dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class AppDependencies {
  AppDependencies({
    required this.preferences,
    SessionStore? sessionStore,
    AppLifecycleCoordinator? lifecycleCoordinator,
    NetworkAvailabilityCoordinator? networkAvailability,
    RealtimeWebSocketClient? realtimeClient,
    SessionRepository? sessionRepository,
    SessionBloc? sessionBloc,
    LocationAccessRepository? locationAccessRepository,
    LocationAccessCubit? locationAccessCubit,
    BookingDraftCubit? bookingDraftCubit,
    BackgroundTelemetry? backgroundTelemetry,
    Dio? dio,
    TabNavigationCoordinator? tabNavigationCoordinator,
  }) : sessionStore = sessionStore ?? SessionStore(),
       lifecycleCoordinator = lifecycleCoordinator ?? AppLifecycleCoordinator(),
       networkAvailability =
           networkAvailability ?? NetworkAvailabilityCoordinator(),
       _realtimeClientOverride = realtimeClient,
       _sessionRepositoryOverride = sessionRepository,
       _sessionBlocOverride = sessionBloc,
       _locationAccessRepositoryOverride = locationAccessRepository,
       _locationAccessCubitOverride = locationAccessCubit,
       _bookingDraftCubitOverride = bookingDraftCubit,
       _backgroundTelemetryOverride = backgroundTelemetry,
       _dioOverride = dio,
       tabNavigationCoordinator =
           tabNavigationCoordinator ?? TabNavigationCoordinator();

  final SharedPreferences preferences;
  final SessionStore sessionStore;
  final AppLifecycleCoordinator lifecycleCoordinator;
  final NetworkAvailabilityCoordinator networkAvailability;
  final TabNavigationCoordinator tabNavigationCoordinator;

  final RealtimeWebSocketClient? _realtimeClientOverride;
  final SessionRepository? _sessionRepositoryOverride;
  final SessionBloc? _sessionBlocOverride;
  final LocationAccessRepository? _locationAccessRepositoryOverride;
  final LocationAccessCubit? _locationAccessCubitOverride;
  final BookingDraftCubit? _bookingDraftCubitOverride;
  final BackgroundTelemetry? _backgroundTelemetryOverride;
  final Dio? _dioOverride;

  late final RefreshableTokenProvider tokenProvider =
      _createRefreshableTokenProvider();

  late final RealtimeWebSocketClient realtimeClient =
      _realtimeClientOverride ??
      RealtimeWebSocketClient(
        uri: EnvConfig.webSocketBaseUri.replace(path: '/api/v1/realtime/ws'),
        tokenProvider: tokenProvider.getToken,
        refreshToken: tokenProvider.refreshAccessToken,
        networkAvailability: networkAvailability,
      );

  BackgroundTelemetry? _backgroundTelemetry;

  BackgroundTelemetry get backgroundTelemetry => _backgroundTelemetry ??=
      _backgroundTelemetryOverride ??
      BackgroundTelemetry(
        apiBaseUri: EnvConfig.apiBaseUri,
        lifecycleCoordinator: lifecycleCoordinator,
        sessionStore: sessionStore,
      );

  late final SessionRepository sessionRepository =
      _sessionRepositoryOverride ??
      SessionRepositoryImpl(
        secureSessionService: sessionStore,
        preferences: preferences,
        remoteRevoker: RemoteSessionRevoker(
          Dio(BaseOptions(baseUrl: EnvConfig.apiBaseUri.toString())),
        ),
        unregisterPush: pushRegistrar.unregister,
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

  late final SessionBloc sessionBloc =
      _sessionBlocOverride ?? SessionBloc(sessionRepository: sessionRepository);

  late final LocationAccessRepository locationAccessRepository =
      _locationAccessRepositoryOverride ?? DeviceLocationAccessRepository();

  late final LocationAccessCubit locationAccessCubit =
      _locationAccessCubitOverride ??
      LocationAccessCubit(repository: locationAccessRepository);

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

  late final LocationRepository locationRepository = LocationRemoteDataSource(
    dio,
  );

  late final BookingDraftCubit bookingDraftCubit =
      _bookingDraftCubitOverride ?? BookingDraftCubit();

  late final AuthDependencies auth = AuthDependencies(
    dio: () => dio,
    sessionStore: sessionStore,
    preferences: preferences,
  );

  late final DriverProfileDependencies driverProfile =
      DriverProfileDependencies(dio: () => dio);

  late final ChatDependencies chat = ChatDependencies(
    dio: () => dio,
    tokenProvider: () => tokenProvider,
    networkAvailability: networkAvailability,
  );

  late final ActiveRideDependencies activeRide = ActiveRideDependencies(
    dio: () => dio,
  );

  late final BookingDependencies booking = BookingDependencies(
    dio: () => dio,
    locationRepository: () => locationRepository,
    driverProfileRepository: () => driverProfile.repository,
    sessionStore: sessionStore,
    backgroundTelemetry: () => backgroundTelemetry,
    realtimeClient: () => realtimeClient,
    lifecycleCoordinator: lifecycleCoordinator,
  );

  late final RideHistoryDependencies rideHistory = RideHistoryDependencies(
    dio: () => dio,
    sessionBloc: () => sessionBloc,
    lifecycleCoordinator: lifecycleCoordinator,
    trackRepository: () => activeRide.trackRepository,
    sessionStore: sessionStore,
    driverProfileRepository: () => driverProfile.repository,
  );

  late final HomeDependencies home = HomeDependencies(dio: () => dio);

  late final InboxDependencies inbox = InboxDependencies(dio: () => dio);

  late final ProfileDependencies profile = ProfileDependencies(
    dio: () => dio,
    sessionStore: sessionStore,
  );

  late final SavedPlacesDependencies savedPlaces = SavedPlacesDependencies(
    preferences: preferences,
    sessionStore: sessionStore,
  );

  late final SettingsDependencies settings = SettingsDependencies(
    dio: () => dio,
    sessionStore: sessionStore,
  );

  late final WelcomeDependencies welcome = WelcomeDependencies(
    preferences: preferences,
  );

  void clearUserStateForSignOut() {
    _runCleanupStep(booking.clearForSignOut);
    _runCleanupStep(profile.clearForSignOut);
    _runCleanupStep(driverProfile.photos.clear);
    final telemetry = _backgroundTelemetry ?? _backgroundTelemetryOverride;
    if (telemetry != null) {
      _runCleanupStep(() {
        unawaited(
          telemetry.stopRideTelemetry().catchError((Object _) {
            // Keep sign-out cleanup non-fatal if stopping telemetry fails.
          }),
        );
      });
    }
  }

  static void _runCleanupStep(void Function() step) {
    try {
      step();
    } catch (_) {
      // Isolate sign-out cleanup steps so one failure does not skip the rest.
    }
  }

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
      onSessionExpired: () =>
          sessionBloc.add(const SessionGuestRequested(expired: true)),
    );
    sessionStore.onActiveRideCleared = provider.flushDeferredExpiry;
    return provider;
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
