import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/ride_history/data/datasources/ride_history_remote_data_source.dart';
import 'package:driver/src/features/ride_history/data/repositories/ride_history_repository_impl.dart';
import 'package:driver/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:driver/src/features/ride_history/presentation/bloc/ride_history_cubit.dart';
import 'package:driver/src/features/ride_history/presentation/pages/ride_details_page.dart';
import 'package:driver/src/features/ride_history/presentation/pages/ride_history_page.dart';
import 'package:driver/src/features/ride_history/ride_history_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:material_ui/material_ui.dart';

class RideHistoryModule._() {
  static void binds(Injector i) {
    i
      ..addLazySingleton<RideHistoryRemoteDataSource>(
        (i) => RideHistoryRemoteDataSourceImpl(i.get<Dio>()),
      )
      ..addLazySingleton<RideHistoryRepository>(
        (i) => RideHistoryRepositoryImpl(
          dataSource: i.get<RideHistoryRemoteDataSource>(),
        ),
      )
      ..addFactory<TripHistoryCubit>(
        (i) => TripHistoryCubit(
          repository: i.get<RideHistoryRepository>(),
          sessionService: i.get<SessionStore>(),
        ),
      );
  }

  static final List<ModularRoute> routes = [
    ChildRoute(
      name: RideHistoryRoutes.tripDetail,
      RideHistoryRoutes.tripDetailPath,
      child: (context, GoRouterState state) {
        final rideId = state.pathParameters['rideId'] ?? '';
        final trip = SafeRouteExtra.asMap(state.extra);
        Widget detail(Map<String, dynamic> trip) => TripDetailPage(
          trip: trip,
          sessionService: Modular.get<SessionStore>(),
          rideRepository: Modular.get<RideRepository>(),
        );
        // Without the trip from the list, as after the app restores the
        // route, the trip is loaded by its id.
        if (trip['id']?.toString() == rideId) return detail(trip);
        return TripDetailLoader(
          rideId: rideId,
          historyRepository: Modular.get<RideHistoryRepository>(),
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
          final cubit = Modular.get<TripHistoryCubit>();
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
