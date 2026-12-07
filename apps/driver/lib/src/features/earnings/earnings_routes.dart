import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/app/navigation/shell_routes.dart';
import 'package:driver/src/features/earnings/presentation/pages/earnings_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

abstract final class EarningsRoutes {
  static const String earnings = 'Earnings';
  static const String earningsPath = 'earnings';
  static const String fullEarningsPath =
      '${AppRoutes.driverModulePath}$earningsPath';
}

class EarningsRoute extends GoRouteData with $EarningsRoute {
  const EarningsRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.none(
        key: state.pageKey,
        name: state.name,
        child: BlocProvider(
          create: (_) {
            final cubit = context.dependencies.earnings.createEarningsCubit();
            unawaited(cubit.load());
            return cubit;
          },
          child: const EarningsPage(),
        ),
      );
}
