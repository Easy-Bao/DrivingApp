import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/features/notifications/presentation/pages/notifications_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

part 'notifications_routes.g.dart';

abstract final class NotificationsRoutes {
  static const String notifications = 'DriverNotifications';
  static const String notificationsPath = 'account/notifications';
  static const String fullNotificationsPath =
      '${AppRoutes.driverModulePath}$notificationsPath';
}

List<RouteBase> get notificationsRoutes => $appRoutes;

@TypedGoRoute<DriverNotificationsRoute>(
  path: NotificationsRoutes.fullNotificationsPath,
  name: NotificationsRoutes.notifications,
)
class DriverNotificationsRoute extends GoRouteData
    with $DriverNotificationsRoute {
  const DriverNotificationsRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: BlocProvider(
          create: (_) {
            final cubit = context.dependencies.notifications
                .createNotificationsCubit();
            unawaited(cubit.load());
            return cubit;
          },
          child: const NotificationsPage(),
        ),
      );
}
