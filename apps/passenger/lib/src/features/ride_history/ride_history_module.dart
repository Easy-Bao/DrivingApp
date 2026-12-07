import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_history/ride_history_bloc.dart';
import 'package:passenger/src/features/ride_history/presentation/pages/ride_details_page.dart';
import 'package:passenger/src/features/ride_history/presentation/pages/ride_history_page.dart';
import 'package:passenger/src/features/ride_history/presentation/pages/trip_completion_page.dart';
import 'package:passenger/src/features/ride_history/presentation/pages/trip_unavailable_page.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';
import 'package:passenger/src/features/ride_history/ride_history_routes.dart';

class RideHistoryModule._() {
  static List<ModularRoute> routes = [
    ChildRoute(
      name: RideHistoryRoutes.rideDetails,
      RideHistoryRoutes.rideDetailsPath,
      child: (context, GoRouterState state) {
        final dependencies = context.dependencies;
        final extra = state.extra;
        final ride = extra is RideHistory ? extra : null;
        final (initialRide, showRatingAction) = switch (extra) {
          final RideSnapshot snapshot => (snapshot, true),
          (
            ride: final RideSnapshot snapshot,
            showRatingAction: final bool show,
          ) =>
            (snapshot, show),
          _ => (null, true),
        };
        return RideDetailsPage(
          ride: ride,
          rideId: ride?.id ?? initialRide?.id,
          initialRide: initialRide,
          showRatingAction: showRatingAction,
          trackRepository: dependencies.activeRide.trackRepository,
          sessionService: dependencies.sessionStore,
          profileRepository: dependencies.driverProfile.repository,
        );
      },
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
    ChildRoute(
      name: RideHistoryRoutes.passengerRating,
      RideHistoryRoutes.passengerRatingPath,
      child: (context, GoRouterState state) {
        final dependencies = context.dependencies;
        final rideId = state.uri.queryParameters['rideId'] ?? '';
        return RideDetailsPage(
          rideId: rideId,
          trackRepository: dependencies.activeRide.trackRepository,
          sessionService: dependencies.sessionStore,
          profileRepository: dependencies.driverProfile.repository,
        );
      },
      transition: AppTransitions.modal.toTop,
      transitionDuration: AppTransitions.modalDuration,
    ),
    ChildRoute(
      name: RideHistoryRoutes.tripCompletion,
      RideHistoryRoutes.tripCompletionPath,
      child: (context, GoRouterState state) {
        final (ride, returnToReceipt) = switch (state.extra) {
          final RideSnapshot ride => (ride, false),
          (ride: final RideSnapshot ride, returnToReceipt: final bool back) => (
            ride,
            back,
          ),
          _ => (null, false),
        };
        if (ride == null) {
          return const TripUnavailablePage();
        }
        return TripCompletionPage(
          ride: ride,
          detailsCubit: context.dependencies.rideHistory
              .createRideDetailsCubit(),
          returnToReceipt: returnToReceipt,
        );
      },
      transition: AppTransitions.modal.toTop,
      transitionDuration: AppTransitions.modalDuration,
    ),
  ];

  static List<ModularRoute> shellRoutes = [
    ChildRoute(
      name: RideHistoryRoutes.rideHistory,
      RideHistoryRoutes.rideHistoryPath,
      child: (context, GoRouterState state) => BlocProvider<RideHistoryBloc>(
        create: (_) => context.dependencies.rideHistory.createRideHistoryBloc(),
        child: const RideHistoryPage(),
      ),
      transition: AppTransitions.none,
      transitionDuration: Duration.zero,
    ),
  ];
}
