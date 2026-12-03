import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:driver/src/app/navigation/navigation_shell.dart';
import 'package:driver/src/core/config/env_config.dart';
import 'package:driver/src/core/session/session_state_reset.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/telemetry/background_telemetry.dart';
import 'package:driver/src/core/telemetry/location_spool.dart';
import 'package:driver/src/features/active_ride/active_ride_module.dart';
import 'package:driver/src/features/active_ride/domain/services/ride_completion_handler.dart';
import 'package:driver/src/features/auth/domain/services/logout_coordinator.dart';
import 'package:driver/src/features/chat/chat_module.dart';
import 'package:driver/src/features/dashboard/dashboard_module.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:driver/src/features/earnings/earnings_module.dart';
import 'package:driver/src/features/notifications/notifications_module.dart';
import 'package:driver/src/features/performance/performance_module.dart';
import 'package:driver/src/features/profile/profile_module.dart';
import 'package:driver/src/features/ride_history/ride_history_module.dart';
import 'package:driver/src/features/settings/settings_module.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:maps/maps.dart';

class AppRouter extends Module {
  @override
  FutureOr<void> binds(Injector i) {
    ActiveRideModule.binds(i);
    ChatModule.binds(i);
    EarningsModule.binds(i);
    PerformanceModule.binds(i);
    RideHistoryModule.binds(i);
    DashboardModule.binds(i);
    ProfileModule.binds(i);
    NotificationsModule.binds(i);
    SettingsModule.binds(i);

    i
      ..addLazySingleton<RideCompletionHandler>(
        (i) => _DashboardRideCompletionHandler(
          dashboardCubit: i.get<DashboardCubit>(),
        ),
      )
      ..addLazySingleton<LogoutCoordinator>(
        (i) => LogoutCoordinator(
          forceOffline: () async {
            final position = LocationService.lastPosition;
            await i.get<DashboardCubit>().forceOffline(
              lat: position?.latitude ?? 0,
              lng: position?.longitude ?? 0,
            );
          },
          stopTelemetry: () => i.get<BackgroundTelemetry>().stop(),
          disconnectRealtime: () => i.get<RealtimeWebSocketClient>().stop(),
          clearLocationSpool: () => i.get<LocationSpool>().clear(),
          revokeSession: () async => RemoteSessionRevoker(
            Dio(BaseOptions(baseUrl: EnvConfig.apiBaseUri.toString())),
          ).revoke(await i.get<SessionStore>().readRefreshToken()),
          resetSessionState: () => i.get<SessionStateReset>().run(),
          clearSession: () => i.get<SessionStore>().clearSession(),
        ),
      )
      ..addLazySingleton<TabNavigationCoordinator>(
        (_) => TabNavigationCoordinator(),
      );
  }

  @override
  List<ModularRoute> get routes => <ModularRoute>[
    ...DashboardModule.routes,
    ...ActiveRideModule.routes,
    ...ChatModule.routes,
    ...PerformanceModule.routes,
    ...RideHistoryModule.routes,
    ...ProfileModule.routes,
    ...SettingsModule.routes,
    ...NotificationsModule.routes,

    StatefulShellModularRoute(
      builder: (context, GoRouterState state, navigationShell) => ShellLayout(
        navigationShell: navigationShell,
        navigationCoordinator: Modular.get<TabNavigationCoordinator>(),
      ),
      navigatorContainerBuilder: (context, navigationShell, children) =>
          TabBranchContainer(
            navigationShell: navigationShell,
            onNavigationSettled: Modular.get<TabNavigationCoordinator>().commit,
            onPagePositionChanged:
                Modular.get<TabNavigationCoordinator>().updatePagePosition,
            children: children,
          ),
      branches: [
        ModularBranch(routes: DashboardModule.shellRoutes),
        ModularBranch(routes: RideHistoryModule.shellRoutes),
        ModularBranch(routes: EarningsModule.shellRoutes),
        ModularBranch(routes: ProfileModule.accountShellRoutes),
      ],
    ),
  ];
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
