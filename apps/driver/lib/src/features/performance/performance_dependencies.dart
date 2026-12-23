import 'package:dio/dio.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/performance/data/datasources/performance_remote_data_source.dart';
import 'package:driver/src/features/performance/data/repositories/performance_repository_impl.dart';
import 'package:driver/src/features/performance/domain/repositories/performance_repository.dart';
import 'package:driver/src/features/performance/presentation/bloc/performance_cubit.dart';
import 'package:driver/src/features/performance/presentation/bloc/ride_ratings_cubit.dart';

final class PerformanceDependencies {
  PerformanceDependencies({required this._dio, required this._sessionStore});

  final Dio Function() _dio;
  final SessionStore _sessionStore;

  late final PerformanceRemoteDataSource remoteDataSource =
      PerformanceRemoteDataSourceImpl(_dio());

  late final PerformanceRepository repository = PerformanceRepositoryImpl(
    dataSource: remoteDataSource,
  );

  PerformanceCubit createPerformanceCubit() =>
      PerformanceCubit(repository: repository, sessionService: _sessionStore);

  RideRatingsCubit createRideRatingsCubit() =>
      RideRatingsCubit(repository: repository, sessionService: _sessionStore);
}
