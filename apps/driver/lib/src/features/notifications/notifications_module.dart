import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/features/notifications/notifications_routes.dart';
import 'package:driver/src/features/notifications/presentation/pages/notifications_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';

class NotificationsModule._() {
  static final List<ModularRoute> routes = [
    ChildRoute(
      name: NotificationsRoutes.notifications,
      NotificationsRoutes.notificationsPath,
      child: (context, GoRouterState state) => BlocProvider(
        create: (_) {
          final cubit = context.dependencies.notifications
              .createNotificationsCubit();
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
