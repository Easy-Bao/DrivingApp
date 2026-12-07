import 'package:dio/dio.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/ride_history/data/datasources/ride_history_remote_data_source.dart';
import 'package:driver/src/features/ride_history/data/repositories/ride_history_repository_impl.dart';
import 'package:driver/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:driver/src/features/ride_history/presentation/bloc/ride_history_cubit.dart';

final class RideHistoryDependencies {
  RideHistoryDependencies({required this._dio, required this._sessionStore});

  final Dio Function() _dio;
  final SessionStore _sessionStore;

  late final RideHistoryRemoteDataSource remoteDataSource =
      RideHistoryRemoteDataSourceImpl(_dio());

  late final RideHistoryRepository repository = RideHistoryRepositoryImpl(
    dataSource: remoteDataSource,
  );

  TripHistoryCubit createTripHistoryCubit() =>
      TripHistoryCubit(repository: repository, sessionService: _sessionStore);
}
