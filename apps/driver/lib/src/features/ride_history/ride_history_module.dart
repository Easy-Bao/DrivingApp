import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/features/ride_history/presentation/pages/ride_details_page.dart';
import 'package:driver/src/features/ride_history/presentation/pages/ride_history_page.dart';
import 'package:driver/src/features/ride_history/ride_history_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:material_ui/material_ui.dart';

class RideHistoryModule._() {
  static final List<ModularRoute> routes = [
    ChildRoute(
      name: RideHistoryRoutes.tripDetail,
      RideHistoryRoutes.tripDetailPath,
      child: (context, GoRouterState state) {
        final dependencies = context.dependencies;
        final rideId = state.pathParameters['rideId'] ?? '';
        final trip = SafeRouteExtra.asMap(state.extra);
        Widget detail(Map<String, dynamic> trip) => TripDetailPage(
          trip: trip,
          sessionService: dependencies.sessionStore,
          rideRepository: dependencies.rideRepository,
        );
        if (trip['id']?.toString() == rideId) return detail(trip);
        return TripDetailLoader(
          rideId: rideId,
          historyRepository: dependencies.rideHistory.repository,
          builder: detail,
        );
      },
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
  ];

  static final List<ModularRoute> shellRoutes = [
    ChildRoute(
      name: RideHistoryRoutes.tripHistory,
      RideHistoryRoutes.tripHistoryPath,
      child: (context, GoRouterState state) => BlocProvider(
        create: (_) {
          final cubit = context.dependencies.rideHistory
              .createTripHistoryCubit();
          unawaited(cubit.load());
          return cubit;
        },
        child: const TripHistoryPage(),
      ),
      transition: AppTransitions.none,
      transitionDuration: Duration.zero,
    ),
  ];
}
