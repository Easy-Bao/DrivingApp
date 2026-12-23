import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

extension SafeNavigation on BuildContext {
  void popOrGoRoute(GoRouteData fallbackRoute) {
    if (canPop()) {
      pop();
    } else {
      go(fallbackRoute.location);
    }
  }

  void popToOrReplaceWith(GoRouteData route) {
    final matches = GoRouter.of(this)
        .routerDelegate
        .currentConfiguration
        .matches;
    final isBelow =
        matches.length > 1 &&
        matches[matches.length - 2].matchedLocation == route.location;
    if (isBelow) {
      pop();
    } else {
      pushReplacement(route.location);
    }
  }
}
