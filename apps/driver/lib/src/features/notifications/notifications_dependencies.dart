import 'package:dio/dio.dart';
import 'package:driver/src/features/notifications/data/datasources/notifications_remote_data_source.dart';
import 'package:driver/src/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:driver/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_cubit.dart';

final class NotificationsDependencies {
  NotificationsDependencies({required this._dio});

  final Dio Function() _dio;

  late final NotificationsRemoteDataSource remoteDataSource =
      NotificationsRemoteDataSourceImpl(_dio());

  late final NotificationsRepository repository = NotificationsRepositoryImpl(
    dataSource: remoteDataSource,
  );

  NotificationsCubit createNotificationsCubit() =>
      NotificationsCubit(repository: repository);
}
