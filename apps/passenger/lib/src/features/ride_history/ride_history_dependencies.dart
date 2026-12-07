import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/ride_history/data/datasources/ride_history_remote_data_source.dart';
import 'package:passenger/src/features/ride_history/data/repositories/ride_history_repository_impl.dart';
import 'package:passenger/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_details/ride_details_cubit.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_history/ride_history_bloc.dart';

final class RideHistoryDependencies {
  RideHistoryDependencies({
    required this._dio,
    required this._sessionBloc,
    required this._lifecycleCoordinator,
    required this._trackRepository,
    required this._sessionStore,
    required this._driverProfileRepository,
  });

  final Dio Function() _dio;
  final SessionBloc Function() _sessionBloc;
  final AppLifecycleCoordinator _lifecycleCoordinator;
  final TrackRepository Function() _trackRepository;
  final SessionStore _sessionStore;
  final DriverProfileRepository Function() _driverProfileRepository;

  late final RideHistoryRemoteDataSource remoteDataSource =
      RideHistoryRemoteDataSourceImpl(_dio());

  late final RideHistoryRepository repository = RideHistoryRepositoryImpl(
    remoteDataSource: remoteDataSource,
  );

  RideHistoryBloc createRideHistoryBloc() => RideHistoryBloc(
    repository: repository,
    sessionBloc: _sessionBloc(),
    lifecycleCoordinator: _lifecycleCoordinator,
  );

  RideDetailsCubit createRideDetailsCubit() => RideDetailsCubit(
    repository: _trackRepository(),
    sessionService: _sessionStore,
    profileRepository: _driverProfileRepository(),
  );
}
