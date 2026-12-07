import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/home/presentation/pages/home_page.dart';
import 'package:passenger/src/features/saved_places/presentation/bloc/saved_places_cubit.dart';

class HomeModule._() {
  static List<ModularRoute> shellRoutes = [
    ChildRoute(
      name: HomeRoutes.home,
      HomeRoutes.homePath,
      child: (context, GoRouterState state) {
        final dependencies = context.dependencies;
        return MultiBlocProvider(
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
        );
      },
      transition: AppTransitions.none,
      transitionDuration: Duration.zero,
    ),
  ];
}
