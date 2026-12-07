import 'package:dio/dio.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:passenger/src/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:passenger/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';

final class ProfileDependencies {
  ProfileDependencies({required this._dio, required this._sessionStore});

  final Dio Function() _dio;
  final SessionStore _sessionStore;

  late final ProfileRemoteDataSource remoteDataSource =
      ProfileRemoteDataSourceImpl(_dio());

  ProfileRepository? _repository;
  ProfileRepository get repository => _repository ??= ProfileRepositoryImpl(
    remoteDataSource: remoteDataSource,
    sessionService: _sessionStore,
  );

  ProfileCubit? _profileCubit;
  ProfileCubit get profileCubit =>
      _profileCubit ??= ProfileCubit(repository: repository);

  void clearForSignOut() {
    try {
      _repository?.clearCachedProfile();
    } catch (_) {
      // Keep profile cubit cleanup isolated from repository cache errors.
    }
    try {
      _profileCubit?.reset();
    } catch (_) {
      // Keep sign-out cleanup resilient if profile cubit is already closed.
    }
  }
}
