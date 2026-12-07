import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

extension SafeNavigation on BuildContext {
  void popOrGo(String fallbackRouteName) {
    if (canPop()) {
      pop();
    } else {
      goNamed(fallbackRouteName);
    }
  }

  void popOrGoRoute(GoRouteData fallbackRoute) {
    if (canPop()) {
      pop();
    } else {
      go(fallbackRoute.location);
    }
  }
}
