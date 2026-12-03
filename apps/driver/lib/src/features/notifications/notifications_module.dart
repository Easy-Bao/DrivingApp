import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:driver/src/features/notifications/data/datasources/notifications_remote_data_source.dart';
import 'package:driver/src/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:driver/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:driver/src/features/notifications/notifications_routes.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:driver/src/features/notifications/presentation/pages/notifications_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';

class NotificationsModule._() {
  static void binds(Injector i) {
    i
      ..addLazySingleton<NotificationsRemoteDataSource>(
        (i) => NotificationsRemoteDataSourceImpl(i.get<Dio>()),
      )
      ..addLazySingleton<NotificationsRepository>(
        (i) => NotificationsRepositoryImpl(
          dataSource: i.get<NotificationsRemoteDataSource>(),
        ),
      )
      ..addFactory<NotificationsCubit>(
        (i) => NotificationsCubit(repository: i.get<NotificationsRepository>()),
      );
  }

  static final List<ModularRoute> routes = [
    ChildRoute(
      name: NotificationsRoutes.notifications,
      NotificationsRoutes.notificationsPath,
      child: (context, GoRouterState state) => BlocProvider(
        create: (_) {
          final cubit = Modular.get<NotificationsCubit>();
          unawaited(cubit.load());
          return cubit;
        },
        child: const NotificationsPage(),
      ),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
  ];
}
