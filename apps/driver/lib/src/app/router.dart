import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/navigation_shell.dart';
import 'package:driver/src/features/active_ride/active_ride_module.dart';
import 'package:driver/src/features/chat/chat_module.dart';
import 'package:driver/src/features/dashboard/dashboard_module.dart';
import 'package:driver/src/features/earnings/earnings_module.dart';
import 'package:driver/src/features/notifications/notifications_module.dart';
import 'package:driver/src/features/performance/performance_module.dart';
import 'package:driver/src/features/profile/profile_module.dart';
import 'package:driver/src/features/ride_history/ride_history_module.dart';
import 'package:driver/src/features/settings/settings_module.dart';
import 'package:go_router_modular/go_router_modular.dart';

class AppRouter extends Module {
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
        navigationCoordinator: context.dependencies.tabNavigationCoordinator,
      ),
      navigatorContainerBuilder: (context, navigationShell, children) {
        final coordinator = context.dependencies.tabNavigationCoordinator;
        return TabBranchContainer(
          navigationShell: navigationShell,
          onNavigationSettled: coordinator.commit,
          onPagePositionChanged: coordinator.updatePagePosition,
          children: children,
        );
      },
      branches: [
        ModularBranch(routes: DashboardModule.shellRoutes),
        ModularBranch(routes: RideHistoryModule.shellRoutes),
        ModularBranch(routes: EarningsModule.shellRoutes),
        ModularBranch(routes: ProfileModule.accountShellRoutes),
      ],
    ),
  ];
}
