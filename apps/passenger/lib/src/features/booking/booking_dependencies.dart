import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/telemetry/background_telemetry.dart';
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
import 'package:passenger/src/features/booking/presentation/widgets/map_pin_map.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';

final class BookingDependencies {
  BookingDependencies({
    required this._dio,
    required this._locationRepository,
    required this._driverProfileRepository,
    required this._sessionStore,
    required this._backgroundTelemetry,
    required this._realtimeClient,
    required this._lifecycleCoordinator,
  });

  final Dio Function() _dio;
  final LocationRepository Function() _locationRepository;
  final DriverProfileRepository Function() _driverProfileRepository;
  final SessionStore _sessionStore;
  final BackgroundTelemetry Function() _backgroundTelemetry;
  final RealtimeWebSocketClient Function() _realtimeClient;
  final AppLifecycleCoordinator _lifecycleCoordinator;

  late final MapPinMapRetention mapPinMapRetention = MapPinMapRetention();

  late final BookingRemoteDataSource bookingRemoteDataSource =
      BookingRemoteDataSourceImpl(_dio());

  late final DriverDiscoveryRemoteDataSource driverDiscoveryRemoteDataSource =
      DriverDiscoveryRemoteDataSourceImpl(_dio());

  late final FareRemoteDataSource fareRemoteDataSource =
      FareRemoteDataSourceImpl(_dio());

  late final DriverRepository driverRepository = DriverRepositoryImpl(
    discoveryDataSource: driverDiscoveryRemoteDataSource,
    locationRepository: _locationRepository(),
  );

  late final BookingRepository bookingRepository = BookingRepositoryImpl(
    dataSource: bookingRemoteDataSource,
  );

  late final FareRepository fareRepository = FareRepositoryImpl(
    remoteDataSource: fareRemoteDataSource,
  );

  BookingBloc? _bookingBloc;

  BookingBloc get bookingBloc => _bookingBloc ??= BookingBloc(
    driverRepository: driverRepository,
    bookingRepository: bookingRepository,
    driverProfileRepository: _driverProfileRepository(),
    secureSessionService: _sessionStore,
    backgroundTelemetryService: _backgroundTelemetry(),
    realtimeClient: _realtimeClient(),
    lifecycleCoordinator: _lifecycleCoordinator,
  );

  void clearForSignOut() {
    _bookingBloc?.add(const ClearBookingForSignOutEvent());
  }

  LiveMapBloc createLiveMapBloc() => LiveMapBloc();
}
