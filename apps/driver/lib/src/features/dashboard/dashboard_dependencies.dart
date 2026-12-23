import 'package:dio/dio.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/telemetry/background_telemetry.dart';
import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/dashboard/data/datasources/availability_remote_data_source.dart';
import 'package:driver/src/features/dashboard/data/datasources/ride_offer_remote_data_source.dart';
import 'package:driver/src/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:driver/src/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:driver/src/features/performance/domain/repositories/performance_repository.dart';
import 'package:driver/src/features/ride_history/domain/repositories/ride_history_repository.dart';

final class DashboardDependencies {
  DashboardDependencies({
    required this._dio,
    required this._performanceRepository,
    required this._rideHistoryRepository,
    required this._rideRepository,
    required this._sessionStore,
    required this._backgroundTelemetry,
  });

  final Dio Function() _dio;
  final PerformanceRepository Function() _performanceRepository;
  final RideHistoryRepository Function() _rideHistoryRepository;
  final RideRepository Function() _rideRepository;
  final SessionStore _sessionStore;
  final BackgroundTelemetry Function() _backgroundTelemetry;

  late final AvailabilityRemoteDataSource availabilityDataSource =
      AvailabilityRemoteDataSourceImpl(_dio());

  late final RideOfferRemoteDataSource rideOfferDataSource =
      RideOfferRemoteDataSourceImpl(_dio());

  late final DashboardRepository repository = DashboardRepositoryImpl(
    performanceRepository: _performanceRepository(),
    rideHistoryRepository: _rideHistoryRepository(),
    availabilityDataSource: availabilityDataSource,
    rideOfferDataSource: rideOfferDataSource,
    rideRepository: _rideRepository(),
    sessionService: _sessionStore,
    backgroundTelemetryService: _backgroundTelemetry(),
  );

  DashboardCubit? _dashboardCubit;

  DashboardCubit get dashboardCubit => _dashboardCubit ??= DashboardCubit(
    repository: repository,
    readVehicleType: _sessionStore.readVehicleType,
  );

  void resetForSignOut() {
    _dashboardCubit?.resetForSignOut();
  }
}
