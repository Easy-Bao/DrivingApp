import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/widgets/map_pin_map.dart';
import 'package:passenger/src/features/home/data/datasources/device_current_location_data_source.dart';
import 'package:passenger/src/features/home/data/datasources/home_remote_data_source.dart';
import 'package:passenger/src/features/home/data/repositories/current_location_repository_impl.dart';
import 'package:passenger/src/features/home/data/repositories/home_repository_impl.dart';
import 'package:passenger/src/features/home/domain/repositories/current_location_repository.dart';
import 'package:passenger/src/features/home/domain/repositories/home_repository.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/home/presentation/bloc/home/home_cubit.dart';
import 'package:passenger/src/features/home/presentation/pages/home_page.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_history/ride_history_bloc.dart';
import 'package:passenger/src/features/saved_places/presentation/bloc/saved_places_cubit.dart';

class HomeModule._() {
  static void binds(Injector i) {
    i
      ..addLazySingleton<HomeRemoteDataSource>(
        (i) => HomeRemoteDataSourceImpl(i.get<Dio>()),
      )
      ..addLazySingleton<CurrentLocationDataSource>(
        (_) => DeviceCurrentLocationDataSource(),
      )
      ..addLazySingleton<HomeRepository>(
        (i) => HomeRepositoryImpl(
          homeRemoteDataSource: i.get<HomeRemoteDataSource>(),
        ),
      )
      ..addLazySingleton<CurrentLocationRepository>(
        (i) => CurrentLocationRepositoryImpl(
          dataSource: i.get<CurrentLocationDataSource>(),
        ),
      )
      ..addFactory<HomeCubit>(
        (i) => HomeCubit(
          repository: i.get<HomeRepository>(),
          currentLocationRepository: i.get<CurrentLocationRepository>(),
        ),
      );
  }

  static List<ModularRoute> shellRoutes = [
    ChildRoute(
      name: HomeRoutes.home,
      HomeRoutes.homePath,
      child: (context, GoRouterState state) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => Modular.get<HomeCubit>()),
          BlocProvider(create: (_) => Modular.get<RideHistoryBloc>()),
          // The cubit is a module singleton shared by Home and Profile.
          // Passing it by value keeps route disposal from closing the
          // singleton while a saved-place flow is still in progress.
          BlocProvider<SavedPlacesCubit>.value(
            value: Modular.get<SavedPlacesCubit>(),
          ),
        ],
        child: HomePage(
          bookingBloc: Modular.get<BookingBloc>(),
          lifecycleCoordinator: Modular.get<AppLifecycleCoordinator>(),
          sessionService: Modular.get<SessionStore>(),
          trackRepository: Modular.get<TrackRepository>(),
          pinMapRetention: Modular.get<MapPinMapRetention>(),
        ),
      ),
      transition: AppTransitions.none,
      transitionDuration: Duration.zero,
    ),
  ];
}
