import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/features/performance/presentation/pages/performance_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

part 'performance_routes.g.dart';

abstract final class PerformanceRoutes {
  static const String performance = 'DriverPerformance';
  static const String performancePath = 'account/performance';
  static const String fullPerformancePath =
      '${AppRoutes.driverModulePath}$performancePath';
}

List<RouteBase> get performanceRoutes => $appRoutes;

@TypedGoRoute<DriverPerformanceRoute>(
  path: PerformanceRoutes.fullPerformancePath,
  name: PerformanceRoutes.performance,
)
class DriverPerformanceRoute extends GoRouteData with $DriverPerformanceRoute {
  const DriverPerformanceRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) {
                final cubit = context.dependencies.performance
                    .createPerformanceCubit();
                unawaited(cubit.load());
                return cubit;
              },
            ),
            BlocProvider(
              create: (_) {
                final cubit = context.dependencies.performance
                    .createRideRatingsCubit();
                unawaited(cubit.load());
                return cubit;
              },
            ),
          ],
          child: const PerformancePage(),
        ),
      );
}
