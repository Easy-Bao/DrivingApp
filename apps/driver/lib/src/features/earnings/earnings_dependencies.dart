import 'package:dio/dio.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/earnings/data/datasources/earnings_remote_data_source.dart';
import 'package:driver/src/features/earnings/data/repositories/earnings_repository_impl.dart';
import 'package:driver/src/features/earnings/domain/repositories/earnings_repository.dart';
import 'package:driver/src/features/earnings/presentation/bloc/earnings_cubit.dart';

final class EarningsDependencies {
  EarningsDependencies({required this._dio, required this._sessionStore});

  final Dio Function() _dio;
  final SessionStore _sessionStore;

  late final EarningsRemoteDataSource remoteDataSource =
      EarningsRemoteDataSourceImpl(_dio());

  late final EarningsRepository repository = EarningsRepositoryImpl(
    dataSource: remoteDataSource,
  );

  EarningsCubit createEarningsCubit() =>
      EarningsCubit(repository: repository, sessionService: _sessionStore);
}
