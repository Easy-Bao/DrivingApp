import 'package:dio/dio.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/profile/data/datasources/document_remote_data_source.dart';
import 'package:driver/src/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:driver/src/features/profile/data/repositories/document_repository_impl.dart';
import 'package:driver/src/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:driver/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/document_upload/document_upload_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/driver_photo_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/vehicle_photo_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/verification/driver_verification_cubit.dart';

final class ProfileDependencies {
  ProfileDependencies({required this._dio, required this._sessionStore});

  final Dio Function() _dio;
  final SessionStore _sessionStore;

  late final ProfileRemoteDataSource profileRemoteDataSource =
      ProfileRemoteDataSourceImpl(_dio());

  late final DocumentRemoteDataSource documentRemoteDataSource =
      DocumentRemoteDataSourceImpl(_dio());

  late final DocumentRepository documentRepository = DocumentRepositoryImpl(
    documentRemoteDataSource,
  );

  late final ProfileRepository repository = ProfileRepositoryImpl(
    profileDataSource: profileRemoteDataSource,
    sessionService: _sessionStore,
  );

  AccountCubit? _accountCubit;

  AccountCubit get accountCubit =>
      _accountCubit ??= AccountCubit(repository: repository);

  DocumentUploadCubit createDocumentUploadCubit() => DocumentUploadCubit(
    documentRepository,
    onSummaryUpdated: verificationCubit.syncSummary,
  );

  late final DriverVerificationCubit verificationCubit =
      DriverVerificationCubit(documentRepository, onSummary: photoCubit.sync);

  late final DriverPhotoCubit photoCubit = DriverPhotoCubit(documentRepository);

  VehiclePhotoCubit createVehiclePhotoCubit() =>
      VehiclePhotoCubit(documentRepository);

  void resetForSignOut() {
    _accountCubit?.reset();
    verificationCubit.reset();
    photoCubit.reset();
  }
}
