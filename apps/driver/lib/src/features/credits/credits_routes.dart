import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/features/credits/presentation/pages/credits_page.dart';
import 'package:driver/src/features/credits/presentation/pages/top_up_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

part 'credits_routes.g.dart';

abstract final class CreditsRoutes {
  static const String credits = 'DriverCredits';
  static const String creditsPath = 'account/credits';
  static const String fullCreditsPath =
      '${AppRoutes.driverModulePath}$creditsPath';
  static const String topUp = 'DriverCreditTopUp';
  static const String fullTopUpPath = '$fullCreditsPath/top-up';
}

List<RouteBase> get creditsRoutes => $appRoutes;

@TypedGoRoute<DriverCreditsRoute>(
  path: CreditsRoutes.fullCreditsPath,
  name: CreditsRoutes.credits,
)
class DriverCreditsRoute extends GoRouteData with $DriverCreditsRoute {
  const DriverCreditsRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: BlocProvider(
          create: (_) {
            final cubit = context.dependencies.credits.createCreditsCubit();
            unawaited(cubit.load());
            return cubit;
          },
          child: const CreditsPage(),
        ),
      );
}

@TypedGoRoute<DriverCreditTopUpRoute>(
  path: CreditsRoutes.fullTopUpPath,
  name: CreditsRoutes.topUp,
)
class DriverCreditTopUpRoute extends GoRouteData with $DriverCreditTopUpRoute {
  const DriverCreditTopUpRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: BlocProvider(
          create: (_) {
            final cubit = context.dependencies.credits.createTopUpCubit();
            unawaited(cubit.load());
            return cubit;
          },
          child: const TopUpPage(),
        ),
      );
}
