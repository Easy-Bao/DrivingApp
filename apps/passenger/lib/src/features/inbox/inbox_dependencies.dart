import 'package:dio/dio.dart';
import 'package:passenger/src/features/inbox/data/datasources/inbox_remote_data_source.dart';
import 'package:passenger/src/features/inbox/data/repositories/inbox_repository_impl.dart';
import 'package:passenger/src/features/inbox/domain/repositories/inbox_repository.dart';
import 'package:passenger/src/features/inbox/presentation/bloc/inbox_cubit.dart';

final class InboxDependencies {
  InboxDependencies({required this._dio});

  final Dio Function() _dio;

  late final InboxRemoteDataSource remoteDataSource = InboxRemoteDataSourceImpl(
    _dio(),
  );

  late final InboxRepository repository = InboxRepositoryImpl(
    remoteDataSource: remoteDataSource,
  );

  late final InboxCubit inboxCubit = InboxCubit(inboxRepository: repository);
}
