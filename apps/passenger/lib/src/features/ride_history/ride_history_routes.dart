import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/app/navigation/shell_routes.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_history/ride_history_bloc.dart';
import 'package:passenger/src/features/ride_history/presentation/pages/ride_details_page.dart';
import 'package:passenger/src/features/ride_history/presentation/pages/ride_history_page.dart';
import 'package:passenger/src/features/ride_history/presentation/pages/trip_completion_page.dart';
import 'package:passenger/src/features/ride_history/presentation/pages/trip_unavailable_page.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

part 'ride_history_routes.g.dart';

abstract final class RideHistoryRoutes {
  static const String rideDetails = 'RideDetails';
  static const String rideDetailsPath = 'activity/viewDetails';
  static const String fullRideDetailsPath =
      '${AppRoutes.passengerModulePath}$rideDetailsPath';
  static const String passengerRating = 'PassengerRating';
  static const String passengerRatingPath = 'activity/rating';
  static const String fullPassengerRatingPath =
      '${AppRoutes.passengerModulePath}$passengerRatingPath';
  static const String tripCompletion = 'TripCompletion';
  static const String tripCompletionPath = 'activity/payment';
  static const String fullTripCompletionPath =
      '${AppRoutes.passengerModulePath}$tripCompletionPath';
  static const String rideHistory = 'RideHistory';
  static const String rideHistoryPath = 'activity';
  static const String fullRideHistoryPath =
      '${AppRoutes.passengerModulePath}$rideHistoryPath';
}

List<RouteBase> get rideHistoryRoutes => $appRoutes;

final class RideDetailsRouteExtra {
  const RideDetailsRouteExtra.history(this.ride)
    : initialRide = null,
      showRatingAction = true;

  const RideDetailsRouteExtra.snapshot(
    this.initialRide, {
    this.showRatingAction = true,
  }) : ride = null;

  final RideHistory? ride;
  final RideSnapshot? initialRide;
  final bool showRatingAction;
}

final class TripCompletionRouteExtra {
  const TripCompletionRouteExtra({
    required this.ride,
    this.returnToReceipt = false,
  });

  final RideSnapshot ride;
  final bool returnToReceipt;
}

@TypedGoRoute<RideDetailsRoute>(
  path: RideHistoryRoutes.fullRideDetailsPath,
  name: RideHistoryRoutes.rideDetails,
)
class RideDetailsRoute extends GoRouteData with $RideDetailsRoute {
  const RideDetailsRoute({this.$extra});

  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    final (ride, initialRide, showRatingAction) = switch ($extra) {
      final RideDetailsRouteExtra data => (
        data.ride,
        data.initialRide,
        data.showRatingAction,
      ),
      final RideHistory history => (history, null, true),
      final RideSnapshot snapshot => (null, snapshot, true),
      (ride: final RideSnapshot snapshot, showRatingAction: final bool show) =>
        (null, snapshot, show),
      _ => (null, null, true),
    };
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: RideDetailsPage(
        ride: ride,
        rideId: ride?.id ?? initialRide?.id,
        initialRide: initialRide,
        showRatingAction: showRatingAction,
        trackRepository: dependencies.activeRide.trackRepository,
        sessionService: dependencies.sessionStore,
        profileRepository: dependencies.driverProfile.repository,
      ),
    );
  }
}

@TypedGoRoute<PassengerRatingRoute>(
  path: RideHistoryRoutes.fullPassengerRatingPath,
  name: RideHistoryRoutes.passengerRating,
)
class PassengerRatingRoute extends GoRouteData with $PassengerRatingRoute {
  const PassengerRatingRoute({
    @TypedQueryParameter(name: 'rideId') this.rideId,
  });

  final String? rideId;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    return AppTransitionPage<void>.modal(
      key: state.pageKey,
      name: state.name,
      child: RideDetailsPage(
        rideId: rideId ?? '',
        trackRepository: dependencies.activeRide.trackRepository,
        sessionService: dependencies.sessionStore,
        profileRepository: dependencies.driverProfile.repository,
      ),
    );
  }
}

@TypedGoRoute<TripCompletionRoute>(
  path: RideHistoryRoutes.fullTripCompletionPath,
  name: RideHistoryRoutes.tripCompletion,
)
class TripCompletionRoute extends GoRouteData with $TripCompletionRoute {
  const TripCompletionRoute({this.$extra});

  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final (ride, returnToReceipt) = switch ($extra) {
      final TripCompletionRouteExtra data => (data.ride, data.returnToReceipt),
      final RideSnapshot snapshot => (snapshot, false),
      (ride: final RideSnapshot snapshot, returnToReceipt: final bool back) => (
        snapshot,
        back,
      ),
      _ => (null, false),
    };
    final child = ride == null
        ? const TripUnavailablePage()
        : TripCompletionPage(
            ride: ride,
            detailsCubit: context.dependencies.rideHistory
                .createRideDetailsCubit(),
            returnToReceipt: returnToReceipt,
          );
    return AppTransitionPage<void>.modal(
      key: state.pageKey,
      name: state.name,
      child: child,
    );
  }
}

class RideHistoryRoute extends GoRouteData with $RideHistoryRoute {
  const RideHistoryRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.none(
        key: state.pageKey,
        name: state.name,
        child: BlocProvider<RideHistoryBloc>(
          create: (_) =>
              context.dependencies.rideHistory.createRideHistoryBloc(),
          child: const RideHistoryPage(),
        ),
      );
}
