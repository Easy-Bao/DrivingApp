import 'dart:async';

import 'package:material_ui/material_ui.dart';

final class AppNavigationObserver extends NavigatorObserver {
  final _routePopEvents = StreamController<void>.broadcast(sync: true);

  Stream<void> get routePopEvents => _routePopEvents.stream;

  Future<void> dispose() => _routePopEvents.close();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (route is PageRoute && !_routePopEvents.isClosed) {
      _routePopEvents.add(null);
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    if (route is PageRoute && !_routePopEvents.isClosed) {
      _routePopEvents.add(null);
    }
  }
}

final appNavigationObserver = AppNavigationObserver();
