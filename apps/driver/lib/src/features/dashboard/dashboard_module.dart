import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:driver/src/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';

class DashboardModule._() {
  static List<ModularRoute> routes = [];

  static List<ModularRoute> shellRoutes = [
    ChildRoute(
      name: DashboardRoutes.dashboard,
      DashboardRoutes.dashboardPath,
      child: (context, GoRouterState state) {
        final dependencies = context.dependencies;
        final cubit = dependencies.dashboard.dashboardCubit;
        unawaited(cubit.initialize());
        return BlocProvider.value(
          value: cubit,
          child: DashboardPage(
            lifecycleCoordinator: dependencies.lifecycleCoordinator,
            realtimeClient: dependencies.realtimeClient,
          ),
        );
      },
      transition: AppTransitions.none,
      transitionDuration: Duration.zero,
    ),
  ];
}
