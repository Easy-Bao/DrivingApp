import 'package:dio/dio.dart';
import 'package:passenger/src/features/home/data/datasources/device_current_location_data_source.dart';
import 'package:passenger/src/features/home/data/datasources/home_remote_data_source.dart';
import 'package:passenger/src/features/home/data/repositories/current_location_repository_impl.dart';
import 'package:passenger/src/features/home/data/repositories/home_repository_impl.dart';
import 'package:passenger/src/features/home/domain/repositories/current_location_repository.dart';
import 'package:passenger/src/features/home/domain/repositories/home_repository.dart';
import 'package:passenger/src/features/home/presentation/bloc/home/home_cubit.dart';

final class HomeDependencies {
  HomeDependencies({required this._dio});

  final Dio Function() _dio;

  late final HomeRemoteDataSource remoteDataSource = HomeRemoteDataSourceImpl(
    _dio(),
  );

  late final CurrentLocationDataSource currentLocationDataSource =
      DeviceCurrentLocationDataSource();

  late final HomeRepository repository = HomeRepositoryImpl(
    homeRemoteDataSource: remoteDataSource,
  );

  late final CurrentLocationRepository currentLocationRepository =
      CurrentLocationRepositoryImpl(dataSource: currentLocationDataSource);

  HomeCubit createHomeCubit() => HomeCubit(
    repository: repository,
    currentLocationRepository: currentLocationRepository,
  );
}
