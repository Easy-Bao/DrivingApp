import 'package:go_router_modular/go_router_modular.dart';
import 'package:material_ui/material_ui.dart';

extension SafeNavigation on BuildContext {
  void popOrGo(String fallbackRouteName) {
    if (canPop()) {
      pop();
    } else {
      goNamed(fallbackRouteName);
    }
  }
}
