import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/features/performance/performance_routes.dart';
import 'package:driver/src/features/performance/presentation/pages/performance_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';

class PerformanceModule._() {
  static final List<ModularRoute> routes = [
    ChildRoute(
      name: PerformanceRoutes.performance,
      PerformanceRoutes.performancePath,
      child: (context, GoRouterState state) => BlocProvider(
        create: (_) {
          final cubit = context.dependencies.performance
              .createPerformanceCubit();
          unawaited(cubit.load());
          return cubit;
        },
        child: const PerformancePage(),
      ),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
  ];
}
