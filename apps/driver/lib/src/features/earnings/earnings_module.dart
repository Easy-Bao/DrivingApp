import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/features/earnings/earnings_routes.dart';
import 'package:driver/src/features/earnings/presentation/pages/earnings_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';

class EarningsModule._() {
  static final List<ModularRoute> shellRoutes = [
    ChildRoute(
      name: EarningsRoutes.earnings,
      EarningsRoutes.earningsPath,
      child: (context, GoRouterState state) => BlocProvider(
        create: (_) {
          final cubit = context.dependencies.earnings.createEarningsCubit();
          unawaited(cubit.load());
          return cubit;
        },
        child: const EarningsPage(),
      ),
      transition: AppTransitions.none,
      transitionDuration: Duration.zero,
    ),
  ];
}
