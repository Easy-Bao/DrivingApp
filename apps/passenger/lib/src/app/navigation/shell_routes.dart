import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/navigation_shell.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/inbox/inbox_routes.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_session_loader.dart';
import 'package:passenger/src/features/profile/profile_routes.dart';
import 'package:passenger/src/features/ride_history/ride_history_routes.dart';

part 'shell_routes.g.dart';

List<RouteBase> get passengerShellRoutes => $appRoutes;

@TypedStatefulShellRoute<PassengerShellRouteData>(
  branches: <TypedStatefulShellBranch<StatefulShellBranchData>>[
    TypedStatefulShellBranch<HomeBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<HomeRoute>(
          path: HomeRoutes.fullHomePath,
          name: HomeRoutes.home,
        ),
      ],
    ),
    TypedStatefulShellBranch<RideHistoryBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<RideHistoryRoute>(
          path: RideHistoryRoutes.fullRideHistoryPath,
          name: RideHistoryRoutes.rideHistory,
        ),
      ],
    ),
    TypedStatefulShellBranch<InboxBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<InboxRoute>(
          path: InboxRoutes.fullInboxPath,
          name: InboxRoutes.inbox,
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
class PassengerShellRouteData extends StatefulShellRouteData {
  const PassengerShellRouteData();

  @override
  Widget builder(
    BuildContext context,
    GoRouterState state,
    StatefulNavigationShell navigationShell,
  ) {
    final dependencies = context.dependencies;
    final bookingBloc = dependencies.booking.bookingBloc;
    return BlocProvider<ProfileCubit>.value(
      value: dependencies.profile.profileCubit,
      child: ProfileSessionLoader(
        child: ShellLayout(
          inboxCubit: dependencies.inbox.inboxCubit,
          bookingBloc: bookingBloc,
          bookingStates: bookingBloc.stream,
          realtimeClient: dependencies.realtimeClient,
          lifecycleCoordinator: dependencies.lifecycleCoordinator,
          navigationCoordinator: dependencies.tabNavigationCoordinator,
          sessionService: dependencies.sessionStore,
          navigationShell: navigationShell,
        ),
      ),
    );
  }

  static Widget $navigatorContainerBuilder(
    BuildContext context,
    StatefulNavigationShell navigationShell,
    List<Widget> children,
  ) {
    final coordinator = context.dependencies.tabNavigationCoordinator;
    return BlocSelector<SessionBloc, SessionState, bool>(
      selector: (state) => state.isAuthenticated,
      builder: (context, isAuthenticated) => TabBranchContainer(
        navigationShell: navigationShell,
        allowUserNavigation: isAuthenticated,
        onNavigationSettled: coordinator.commit,
        onPagePositionChanged: coordinator.updatePagePosition,
        children: children,
      ),
    );
  }
}

class HomeBranchData extends StatefulShellBranchData {
  const HomeBranchData();
}

class RideHistoryBranchData extends StatefulShellBranchData {
  const RideHistoryBranchData();
}

class InboxBranchData extends StatefulShellBranchData {
  const InboxBranchData();
}

class ProfileBranchData extends StatefulShellBranchData {
  const ProfileBranchData();
}
