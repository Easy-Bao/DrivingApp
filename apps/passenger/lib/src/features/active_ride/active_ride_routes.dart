import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/features/active_ride/presentation/pages/track_driver_page.dart';
import 'package:passenger/src/features/active_ride/presentation/pages/track_driver_page_loader.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';

part 'active_ride_routes.g.dart';

abstract final class ActiveRideRoutes {
  static const String trackDriver = 'ActivityTrackDriver';
  static const String trackDriverPath = 'activity/trackDriver';
  static const String fullTrackDriverPath =
      '${AppRoutes.passengerModulePath}$trackDriverPath';
}

List<RouteBase> get activeRideRoutes => $appRoutes;

final class TrackDriverRouteExtra {
  const TrackDriverRouteExtra.snapshot(this.snapshot) : rideId = null;

  const TrackDriverRouteExtra.rideId(this.rideId) : snapshot = null;

  final RideSnapshot? snapshot;
  final String? rideId;
}

@TypedGoRoute<TrackDriverRoute>(
  path: ActiveRideRoutes.fullTrackDriverPath,
  name: ActiveRideRoutes.trackDriver,
)
class TrackDriverRoute extends GoRouteData with $TrackDriverRoute {
  const TrackDriverRoute({this.$extra});

  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    void onRideTerminated() {
      dependencies.booking.bookingBloc.add(const ResetBookingEvent());
    }

    final (ride, rideId) = switch ($extra) {
      final TrackDriverRouteExtra data => (data.snapshot, data.rideId),
      final RideSnapshot snapshot => (snapshot, null),
      final Map<Object?, Object?> payload => (
        RideSnapshot.fromJson(Map<String, dynamic>.from(payload)),
        null,
      ),
      final String id => (null, id),
      _ => (null, null),
    };

    final child = ride == null
        ? TrackDriverPageLoader(
            rideId: rideId,
            trackRepository: dependencies.activeRide.trackRepository,
            chatRepositoryFactory: dependencies.chat.repositoryFactory,
            sessionService: dependencies.sessionStore,
            lifecycleCoordinator: dependencies.lifecycleCoordinator,
            onRideTerminated: onRideTerminated,
            realtimeClient: dependencies.realtimeClient,
          )
        : TrackDriverPage(
            ride: ride,
            trackRepository: dependencies.activeRide.trackRepository,
            chatRepositoryFactory: dependencies.chat.repositoryFactory,
            sessionService: dependencies.sessionStore,
            lifecycleCoordinator: dependencies.lifecycleCoordinator,
            onRideTerminated: onRideTerminated,
            realtimeClient: dependencies.realtimeClient,
          );

    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: child,
    );
  }
}
