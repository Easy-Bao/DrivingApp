import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/navigation_shell.dart';
import 'package:passenger/src/features/active_ride/active_ride_module.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/booking/booking_module.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/chat/chat_module.dart';
import 'package:passenger/src/features/home/home_module.dart';
import 'package:passenger/src/features/inbox/inbox_module.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_session_loader.dart';
import 'package:passenger/src/features/profile/profile_module.dart';
import 'package:passenger/src/features/ride_history/ride_history_module.dart';
import 'package:passenger/src/features/saved_places/saved_places_module.dart';
import 'package:passenger/src/features/settings/settings_module.dart';

class AppRouter extends Module {
  @override
  List<ModularRoute> get routes => <ModularRoute>[
    ...RideHistoryModule.routes,
    ...ActiveRideModule.routes(
      onRideTerminated: (context) {
        context.dependencies.booking.bookingBloc.add(const ResetBookingEvent());
      },
    ),
    ...BookingModule.routes,
    ...SavedPlacesModule.routes,
    ...ChatModule.routes,
    ...ProfileModule.routes,
    ...SettingsModule.routes,
    StatefulShellModularRoute(
      builder: (context, GoRouterState state, navigationShell) {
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
      },
      navigatorContainerBuilder: (context, navigationShell, children) {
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
      },
      branches: [
        ModularBranch(routes: HomeModule.shellRoutes),
        ModularBranch(routes: RideHistoryModule.shellRoutes),
        ModularBranch(routes: InboxModule.shellRoutes),
        ModularBranch(routes: ProfileModule.shellRoutes),
      ],
    ),
  ];
}
