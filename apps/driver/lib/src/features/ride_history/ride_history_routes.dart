import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/app/navigation/shell_routes.dart';
import 'package:driver/src/features/ride_history/presentation/pages/ride_details_page.dart';
import 'package:driver/src/features/ride_history/presentation/pages/ride_history_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

part 'ride_history_routes.g.dart';

abstract final class RideHistoryRoutes {
  static const String tripHistory = 'TripHistory';
  static const String tripHistoryPath = 'trips';
  static const String fullTripHistoryPath =
      '${AppRoutes.driverModulePath}$tripHistoryPath';
  static const String tripDetail = 'TripDetail';
  static const String tripDetailPath = 'trips/:rideId';
  static const String fullTripDetailPath =
      '${AppRoutes.driverModulePath}$tripDetailPath';
}

List<RouteBase> get rideHistoryRoutes => $appRoutes;

final class TripDetailRouteExtra {
  const TripDetailRouteExtra({required this.trip});

  final Map<String, dynamic> trip;
}

class TripHistoryRoute extends GoRouteData with $TripHistoryRoute {
  const TripHistoryRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.none(
        key: state.pageKey,
        name: state.name,
        child: BlocProvider(
          create: (_) {
            final cubit = context.dependencies.rideHistory
                .createTripHistoryCubit();
            unawaited(cubit.load());
            return cubit;
          },
          child: const TripHistoryPage(),
        ),
      );
}

@TypedGoRoute<TripDetailRoute>(
  path: RideHistoryRoutes.fullTripDetailPath,
  name: RideHistoryRoutes.tripDetail,
)
class TripDetailRoute extends GoRouteData with $TripDetailRoute {
  const TripDetailRoute({required this.rideId, this.$extra});

  final String rideId;
  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    final trip = switch ($extra) {
      TripDetailRouteExtra(:final trip) => trip,
      _ => SafeRouteExtra.asMap($extra),
    };
    Widget detail(Map<String, dynamic> trip) => TripDetailPage(
      trip: trip,
      sessionService: dependencies.sessionStore,
      rideRepository: dependencies.rideRepository,
    );
    final Widget child = trip['id']?.toString() == rideId
        ? detail(trip)
        : TripDetailLoader(
            rideId: rideId,
            historyRepository: dependencies.rideHistory.repository,
            builder: detail,
          );
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: child,
    );
  }
}
