import 'package:dio/dio.dart';
import 'package:passenger/src/features/driver_profile/data/datasources/driver_profile_remote_data_source.dart';
import 'package:passenger/src/features/driver_profile/data/repositories/driver_photo_repository_impl.dart';
import 'package:passenger/src/features/driver_profile/data/repositories/driver_profile_repository_impl.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_photo_repository.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';

final class DriverProfileDependencies {
  DriverProfileDependencies({required this._dio});

  final Dio Function() _dio;

  late final DriverProfileRemoteDataSource remoteDataSource =
      DriverProfileRemoteDataSourceImpl(_dio());

  late final DriverPhotoRepository photos = DriverPhotoRepositoryImpl(
    dataSource: remoteDataSource,
  );

  late final DriverProfileRepository repository = DriverProfileRepositoryImpl(
    dataSource: remoteDataSource,
  );
}
