import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/telemetry/background_telemetry.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/booking/data/datasources/booking_remote_data_source.dart';
import 'package:passenger/src/features/booking/data/datasources/driver_discovery_remote_data_source.dart';
import 'package:passenger/src/features/booking/data/datasources/fare_remote_data_source.dart';
import 'package:passenger/src/features/booking/data/repositories/booking_repository_impl.dart';
import 'package:passenger/src/features/booking/data/repositories/driver_repository_impl.dart';
import 'package:passenger/src/features/booking/data/repositories/fare_repository_impl.dart';
import 'package:passenger/src/features/booking/domain/repositories/booking_repository.dart';
import 'package:passenger/src/features/booking/domain/repositories/driver_repository.dart';
import 'package:passenger/src/features/booking/domain/repositories/fare_repository.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/live_map/live_map_bloc.dart';
import 'package:passenger/src/features/booking/presentation/pages/destination_map_page.dart';
import 'package:passenger/src/features/booking/presentation/pages/finding_driver_page.dart';
import 'package:passenger/src/features/booking/presentation/pages/map_pin_page.dart';
import 'package:passenger/src/features/booking/presentation/pages/ride_selection_page.dart';
import 'package:passenger/src/features/booking/presentation/pages/search_destination_page.dart';
import 'package:passenger/src/features/booking/presentation/widgets/destination_search_map.dart';
import 'package:passenger/src/features/booking/presentation/widgets/map_pin_map.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';

class BookingModule._() {
  static void binds(Injector i) {
    i
      ..addLazySingleton<MapPinMapRetention>((_) => MapPinMapRetention())
      ..addLazySingleton<BookingRemoteDataSource>(
        (i) => BookingRemoteDataSourceImpl(i.get<Dio>()),
      )
      ..addLazySingleton<DriverDiscoveryRemoteDataSource>(
        (i) => DriverDiscoveryRemoteDataSourceImpl(i.get<Dio>()),
      )
      ..addLazySingleton<FareRemoteDataSource>(
        (i) => FareRemoteDataSourceImpl(i.get<Dio>()),
      )
      ..addLazySingleton<DriverRepository>(
        (i) => DriverRepositoryImpl(
          discoveryDataSource: i.get<DriverDiscoveryRemoteDataSource>(),
          locationRepository: i.get<LocationRepository>(),
        ),
      )
      ..addLazySingleton<BookingRepository>(
        (i) =>
            BookingRepositoryImpl(dataSource: i.get<BookingRemoteDataSource>()),
      )
      ..addLazySingleton<FareRepository>(
        (i) =>
            FareRepositoryImpl(remoteDataSource: i.get<FareRemoteDataSource>()),
      )
      ..addLazySingleton<BookingBloc>(
        (i) => BookingBloc(
          driverRepository: i.get<DriverRepository>(),
          bookingRepository: i.get<BookingRepository>(),
          driverProfileRepository: i.get<DriverProfileRepository>(),
          secureSessionService: i.get<SessionStore>(),
          backgroundTelemetryService: i.get<BackgroundTelemetry>(),
          realtimeClient: i.get<RealtimeWebSocketClient>(),
          lifecycleCoordinator: i.get<AppLifecycleCoordinator>(),
        ),
      )
      ..addFactory<LiveMapBloc>((_) => LiveMapBloc());
  }

  static List<ModularRoute> routes = [
    ChildRoute(
      name: BookingRoutes.searchDestination,
      BookingRoutes.searchDestinationPath,
      child: (context, GoRouterState state) => SearchDestinationPage(
        pickupAddress: state.uri.queryParameters['pickupAddress'],
        autofocusSearch: state.uri.queryParameters['focus'] == '1',
        returnToMapPin: state.uri.queryParameters['returnToMapPin'] == '1',
        lifecycleCoordinator: Modular.get<AppLifecycleCoordinator>(),
        mapRetention: switch (state.extra) {
          final DestinationSearchMapRetention retention => retention,
          _ => null,
        },
      ),
      transition: AppTransitions.fade,
      transitionDuration: AppTransitions.fadeDuration,
    ),
    ChildRoute(
      name: BookingRoutes.destinationMap,
      BookingRoutes.destinationMapPath,
      child: (context, GoRouterState state) {
        final data = RoutePayload.from(
          extra: state.extra,
          queryParameters: state.uri.queryParameters,
        );
        final latitude = data.doubleValue('lat');
        final longitude = data.doubleValue('lng');
        if (latitude == null || longitude == null) {
          return const _BookingUnavailablePage(
            message: 'Location data is unavailable.',
          );
        }
        return DestinationMapPage(
          placeName: data.string('title') ?? 'Location',
          placeSubtitle: data.string('subtitle') ?? '',
          destinationLat: latitude,
          destinationLng: longitude,
        );
      },
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
    ChildRoute(
      name: BookingRoutes.mapPin,
      BookingRoutes.mapPinPath,
      child: (context, GoRouterState state) => MapPinPage(
        flow: state.uri.queryParameters['savedPlace'] == '1'
            ? MapPinFlow.savedPlace
            : state.uri.queryParameters['destination'] == '1'
            ? MapPinFlow.destination
            : MapPinFlow.pickup,
        mapRetention: Modular.get<MapPinMapRetention>(),
      ),
      transition: AppTransitions.modal.toTop,
      transitionDuration: AppTransitions.modalDuration,
    ),
    ChildRoute(
      name: BookingRoutes.rideSelection,
      BookingRoutes.rideSelectionPath,
      child: (context, GoRouterState state) {
        final extra = state.extra;
        final data = RoutePayload.from(
          extra: extra,
          queryParameters: state.uri.queryParameters,
        );
        final destination = extra is Place
            ? extra
            : data.object<Place>('destination') ?? _destinationFromQuery(data);
        final distanceKm = data.doubleValue('distanceKm');
        final distance = data.string('distance');
        final duration = data.string('duration');
        if (destination == null) {
          return const _BookingUnavailablePage(
            message: 'Trip route data is unavailable.',
          );
        }
        return BlocProvider<ProfileCubit>.value(
          value: Modular.get<ProfileCubit>(),
          child: BlocProvider<BookingBloc>.value(
            value: Modular.get<BookingBloc>(),
            child: RideSelectionPage(
              destination: destination,
              distance: distance,
              duration: duration,
              distanceKm: distanceKm,

              initialTipAmount: data.intValue('tipAmount') ?? 0,
              initialNotes: data.string('notes') ?? '',
              pickupLatitude: data.doubleValue('pickupLat'),
              pickupLongitude: data.doubleValue('pickupLng'),
              pickupAddress: data.string('pickupAddress'),
              fareRepository: Modular.get<FareRepository>(),
            ),
          ),
        );
      },
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
    ChildRoute(
      name: BookingRoutes.findingDriver,
      BookingRoutes.findingDriverPath,
      child: (context, GoRouterState state) {
        final data = RoutePayload.from(extra: state.extra);
        final destination = data.object<Place>('destination');
        if (destination == null) {
          return const _BookingUnavailablePage(
            message: 'Destination data is unavailable.',
          );
        }
        final fare = data.doubleValue('fare');
        final baseFare = data.doubleValue('baseFare');
        final distance = data.string('distance');
        final duration = data.string('duration');
        if (fare == null || fare <= 0 || distance == null || duration == null) {
          return const _BookingUnavailablePage(
            message: 'Fare and trip data are unavailable.',
          );
        }
        return BlocProvider<LiveMapBloc>(
          create: (_) => Modular.get<LiveMapBloc>(),
          child: FindingDriverPage(
            fare: fare,
            baseFare: baseFare,
            tipAmount: data.intValue('tipAmount'),
            destination: destination,
            distance: distance,
            duration: duration,
            distanceKm: data.doubleValue('distanceKm'),
            durationMinutes: data.doubleValue('durationMinutes'),
            pickupLatitude: data.doubleValue('pickupLat'),
            pickupLongitude: data.doubleValue('pickupLng'),
            pickupAddress: data.string('pickupAddress'),
            passengerNote: data.string('passengerNote') ?? '',
            profileRepository: Modular.get<DriverProfileRepository>(),
            driverRepository: Modular.get<DriverRepository>(),
            lifecycleCoordinator: Modular.get<AppLifecycleCoordinator>(),
            bookingBloc: Modular.get<BookingBloc>(),
          ),
        );
      },
      transition: AppTransitions.modal.toTop,
      transitionDuration: AppTransitions.modalDuration,
    ),
  ];

  static Place? _destinationFromQuery(RoutePayload data) {
    final name = data.string('destinationName');
    final latitude = data.doubleValue('destinationLat');
    final longitude = data.doubleValue('destinationLng');

    if (name == null ||
        name.trim().isEmpty ||
        latitude == null ||
        longitude == null) {
      return null;
    }

    return Place(
      id: data.string('destinationId') ?? name,
      name: name,
      fullAddress: data.string('destinationAddress') ?? name,
      latitude: latitude,
      longitude: longitude,
    );
  }
}

class _BookingUnavailablePage extends StatelessWidget {
  const _BookingUnavailablePage({required this.message});

  final String message;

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
              context.goNamed(HomeRoutes.home);
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
