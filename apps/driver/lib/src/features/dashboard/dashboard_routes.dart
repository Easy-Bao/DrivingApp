import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/app/navigation/shell_routes.dart';
import 'package:driver/src/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

abstract final class DashboardRoutes {
  static const String dashboard = 'Dashboard';
  static const String dashboardPath = 'dashboard';
  static const String fullDashboardPath =
      '${AppRoutes.driverModulePath}$dashboardPath';
}

class DashboardRoute extends GoRouteData with $DashboardRoute {
  const DashboardRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    final cubit = dependencies.dashboard.dashboardCubit;
    unawaited(cubit.initialize());
    return AppTransitionPage<void>.none(
      key: state.pageKey,
      name: state.name,
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: cubit),
          BlocProvider.value(value: dependencies.profile.verificationCubit),
        ],
        child: DashboardPage(
          lifecycleCoordinator: dependencies.lifecycleCoordinator,
          realtimeClient: dependencies.realtimeClient,
        ),
      ),
    );
  }
}
