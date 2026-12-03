import 'package:go_router_modular/go_router_modular.dart';
import 'package:material_ui/material_ui.dart';

extension SafeNavigation on BuildContext {
  /// Goes back, or to [fallbackRouteName] when there is nothing to go back
  /// to, such as after opening the page from a link.
  void popOrGo(String fallbackRouteName) {
    if (canPop()) {
      pop();
    } else {
      goNamed(fallbackRouteName);
    }
  }
}
