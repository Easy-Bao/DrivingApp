import 'package:dio/dio.dart';
import 'package:passenger/src/features/active_ride/data/datasources/ride_remote_data_source.dart';
import 'package:passenger/src/features/active_ride/data/repositories/track_repository_impl.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';

final class ActiveRideDependencies {
  ActiveRideDependencies({required this._dio});

  final Dio Function() _dio;

  late final RideRemoteDataSource remoteDataSource = RideRemoteDataSourceImpl(
    _dio(),
  );

  late final TrackRepository trackRepository = TrackRepositoryImpl(
    remoteDataSource: remoteDataSource,
  );
}
