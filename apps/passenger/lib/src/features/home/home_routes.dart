import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/app/navigation/shell_routes.dart';
import 'package:passenger/src/features/home/presentation/pages/home_page.dart';
import 'package:passenger/src/features/saved_places/presentation/bloc/saved_places_cubit.dart';

abstract final class HomeRoutes {
  static const String home = 'Home';
  static const String homePath = 'home';
  static const String fullHomePath =
      '${AppRoutes.passengerModulePath}$homePath';
}

class HomeRoute extends GoRouteData with $HomeRoute {
  const HomeRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    return AppTransitionPage<void>.none(
      key: state.pageKey,
      name: state.name,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => dependencies.home.createHomeCubit()),
          BlocProvider(
            create: (_) => dependencies.rideHistory.createRideHistoryBloc(),
          ),
          BlocProvider<SavedPlacesCubit>.value(
            value: dependencies.savedPlaces.savedPlacesCubit,
          ),
        ],
        child: HomePage(
          bookingBloc: dependencies.booking.bookingBloc,
          lifecycleCoordinator: dependencies.lifecycleCoordinator,
          sessionService: dependencies.sessionStore,
          trackRepository: dependencies.activeRide.trackRepository,
          pinMapRetention: dependencies.booking.mapPinMapRetention,
        ),
      ),
    );
  }
}
