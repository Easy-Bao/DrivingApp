import 'package:dio/dio.dart';
import 'package:driver/src/features/credits/data/datasources/credits_remote_data_source.dart';
import 'package:driver/src/features/credits/data/repositories/credits_repository_impl.dart';
import 'package:driver/src/features/credits/domain/repositories/credits_repository.dart';
import 'package:driver/src/features/credits/presentation/bloc/credits_cubit.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_cubit.dart';

final class CreditsDependencies {
  CreditsDependencies({required this._dio});

  final Dio Function() _dio;

  late final CreditsRemoteDataSource remoteDataSource =
      CreditsRemoteDataSourceImpl(_dio());

  late final CreditsRepository repository = CreditsRepositoryImpl(
    dataSource: remoteDataSource,
  );

  CreditsCubit createCreditsCubit() => CreditsCubit(repository: repository);

  TopUpCubit createTopUpCubit() => TopUpCubit(repository: repository);
}
