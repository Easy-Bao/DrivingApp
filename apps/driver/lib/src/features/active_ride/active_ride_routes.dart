import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/live_map/live_map_bloc.dart';
import 'package:driver/src/features/active_ride/presentation/pages/driver_trip_page.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

part 'active_ride_routes.g.dart';

abstract final class ActiveRideRoutes {
  static const String trip = 'DriverTrip';
  static const String tripPath = 'ride/trip';
  static const String fullTripPath = '${AppRoutes.driverModulePath}$tripPath';
}

List<RouteBase> get activeRideRoutes => $appRoutes;

final class DriverTripRouteExtra {
  const DriverTripRouteExtra({
    required this.pickup,
    required this.dropoff,
    required this.distance,
    required this.fare,
    this.passengerCount = 1,
    this.rideId,
  });

  final String pickup;
  final String dropoff;
  final double distance;
  final double fare;
  final int passengerCount;
  final String? rideId;

  bool get isValid =>
      distance.isFinite && distance >= 0 && fare.isFinite && fare >= 0;
}

@TypedGoRoute<DriverTripRoute>(
  path: ActiveRideRoutes.fullTripPath,
  name: ActiveRideRoutes.trip,
)
class DriverTripRoute extends GoRouteData with $DriverTripRoute {
  const DriverTripRoute({this.$extra});

  final DriverTripRouteExtra? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final data = $extra;
    final Widget child;
    if (data == null || !data.isValid) {
      child = const _TripUnavailablePage();
    } else {
      final dependencies = context.dependencies;
      child = BlocProvider<LiveMapBloc>(
        create: (_) => dependencies.activeRide.createLiveMapBloc(),
        child: DriverTripPage(
          rideId: data.rideId,
          pickup: data.pickup,
          dropoff: data.dropoff,
          distance: data.distance,
          fare: data.fare,
          passengerCount: data.passengerCount,
          chatRepositoryFactory: dependencies.chat.repositoryFactory,
          sessionService: dependencies.sessionStore,
          lifecycleCoordinator: dependencies.lifecycleCoordinator,
          rideCompletionHandler: dependencies.rideCompletionHandler,
          rideRepository: dependencies.rideRepository,
          realtimeClient: dependencies.realtimeClient,
        ),
      );
    }
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: child,
    );
  }
}

class const _TripUnavailablePage() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              const DashboardRoute().go(context);
            }
          },
          icon: const AppIcon(AppIcons.arrowLeft),
        ),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xxl),
          child: Text(
            "Trip details aren't available. Go back and try again.",
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
