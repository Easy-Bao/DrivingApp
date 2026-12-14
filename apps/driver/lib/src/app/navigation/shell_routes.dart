import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/navigation_shell.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:driver/src/features/earnings/earnings_routes.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:driver/src/features/ride_history/ride_history_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

part 'shell_routes.g.dart';

List<RouteBase> get driverShellRoutes => $appRoutes;

@TypedStatefulShellRoute<DriverShellRouteData>(
  branches: <TypedStatefulShellBranch<StatefulShellBranchData>>[
    TypedStatefulShellBranch<DashboardBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<DashboardRoute>(
          path: DashboardRoutes.fullDashboardPath,
          name: DashboardRoutes.dashboard,
        ),
      ],
    ),
    TypedStatefulShellBranch<RideHistoryBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<TripHistoryRoute>(
          path: RideHistoryRoutes.fullTripHistoryPath,
          name: RideHistoryRoutes.tripHistory,
        ),
      ],
    ),
    TypedStatefulShellBranch<EarningsBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<EarningsRoute>(
          path: EarningsRoutes.fullEarningsPath,
          name: EarningsRoutes.earnings,
        ),
      ],
    ),
    TypedStatefulShellBranch<ProfileBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<AccountRoute>(
          path: ProfileRoutes.fullAccountPath,
          name: ProfileRoutes.account,
        ),
      ],
    ),
  ],
)
class DriverShellRouteData extends StatefulShellRouteData {
  const DriverShellRouteData();

  @override
  Widget builder(
    BuildContext context,
    GoRouterState state,
    StatefulNavigationShell navigationShell,
  ) => ShellLayout(
    navigationShell: navigationShell,
    navigationCoordinator: context.dependencies.tabNavigationCoordinator,
    accountCubit: context.dependencies.profile.accountCubit,
  );

  static Widget $navigatorContainerBuilder(
    BuildContext context,
    StatefulNavigationShell navigationShell,
    List<Widget> children,
  ) {
    final coordinator = context.dependencies.tabNavigationCoordinator;
    return TabBranchContainer(
      navigationShell: navigationShell,
      onNavigationSettled: coordinator.commit,
      onPagePositionChanged: coordinator.updatePagePosition,
      children: children,
    );
  }
}

class DashboardBranchData extends StatefulShellBranchData {
  const DashboardBranchData();
}

class RideHistoryBranchData extends StatefulShellBranchData {
  const RideHistoryBranchData();
}

class EarningsBranchData extends StatefulShellBranchData {
  const EarningsBranchData();
}

class ProfileBranchData extends StatefulShellBranchData {
  const ProfileBranchData();
}
