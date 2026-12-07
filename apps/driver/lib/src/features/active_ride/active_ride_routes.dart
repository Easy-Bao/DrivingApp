import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/live_map/live_map_bloc.dart';
import 'package:driver/src/features/active_ride/presentation/pages/driver_trip_page.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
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
    this.rideId,
  });

  final String pickup;
  final String dropoff;
  final double distance;
  final double fare;
  final String? rideId;

  bool get isValid =>
      distance.isFinite && distance >= 0 && fare.isFinite && fare >= 0;

  static DriverTripRouteExtra? tryParse(Object? extra) {
    if (extra is DriverTripRouteExtra) {
      return extra.isValid ? extra : null;
    }
    final data = RoutePayload.from(extra: extra);
    final pickup = data.string('pickup');
    final dropoff = data.string('dropoff');
    final distance = data.doubleValue('distance');
    final fare = data.doubleValue('fare');
    if (pickup == null ||
        dropoff == null ||
        distance == null ||
        fare == null ||
        !distance.isFinite ||
        distance < 0 ||
        !fare.isFinite ||
        fare < 0) {
      return null;
    }
    return DriverTripRouteExtra(
      pickup: pickup,
      dropoff: dropoff,
      distance: distance,
      fare: fare,
      rideId: data.string('rideId'),
    );
  }
}

@TypedGoRoute<DriverTripRoute>(
  path: ActiveRideRoutes.fullTripPath,
  name: ActiveRideRoutes.trip,
)
class DriverTripRoute extends GoRouteData with $DriverTripRoute {
  const DriverTripRoute({this.$extra});

  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final data = DriverTripRouteExtra.tryParse($extra);
    final Widget child;
    if (data == null) {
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
          icon: const Icon(Icons.arrow_back),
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
