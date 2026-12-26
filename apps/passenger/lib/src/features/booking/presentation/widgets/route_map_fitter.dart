import 'dart:async';
import 'dart:developer' as dev;
import 'dart:math' as math;

import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';

typedef RouteFit = Future<void> Function(
  AppMapController controller,
  List<LatLng> points,
  EdgeInsets insets,
);

/// Keeps a whole route inside the part of the map that the panel leaves free.
class RouteMapFitter {
  RouteMapFitter({required this.resolveInsets, this.fit = _fitBounds});

  static const settleDelay = Duration(milliseconds: 120);
  static const _maxZoom = 15.5;

  /// Returns null while the free part of the map is not known.
  final EdgeInsets? Function() resolveInsets;
  final RouteFit fit;

  AppMapController? _controller;
  List<LatLng> _points = const [];
  List<LatLng>? _shownPoints;
  EdgeInsets? _shownInsets;
  bool _hasUserMovedMap = false;
  Timer? _settle;

  void attach(AppMapController controller) {
    _controller = controller;
    _shownPoints = null;
    _shownInsets = null;
    _hasUserMovedMap = false;
    _show();
  }

  void showRoute(List<LatLng> points) {
    _points = points;
    _show();
  }

  void onPanelResized() {
    _settle?.cancel();
    _settle = Timer(settleDelay, _show);
  }

  void onUserGesture() => _hasUserMovedMap = true;

  void dispose() => _settle?.cancel();

  void _show() {
    final controller = _controller;
    final points = _points;
    if (controller == null ||
        controller.isReleased ||
        points.length < 2 ||
        _hasUserMovedMap) {
      return;
    }
    final insets = resolveInsets();
    if (insets == null) return;
    if (_isSameRoute(points, _shownPoints) && insets == _shownInsets) return;
    _shownPoints = points;
    _shownInsets = insets;
    unawaited(
      fit(controller, points, insets).catchError((Object error) {
        dev.log('Unable to show the whole route: $error');
      }),
    );
  }

  static bool _isSameRoute(List<LatLng> points, List<LatLng>? shown) {
    if (identical(points, shown)) return true;
    if (points.length != shown?.length) return false;
    for (final (index, point) in points.indexed) {
      final other = shown![index];
      if (point.latitude != other.latitude ||
          point.longitude != other.longitude) {
        return false;
      }
    }
    return true;
  }

  static Future<void> _fitBounds(
    AppMapController controller,
    List<LatLng> points,
    EdgeInsets insets,
  ) => MapProvider.fitBounds(
    controller,
    points,
    viewportPadding: insets,
    maxZoom: _maxZoom,
  );
}

/// The panel over the bottom of a route map. Tells when its height changes.
class RouteMapPanel extends StatelessWidget {
  const RouteMapPanel({
    super.key,
    required this.onResized,
    required this.child,
  });

  final VoidCallback onResized;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          onResized();
          return false;
        },
        child: SizeChangedLayoutNotifier(child: MapStageSheet(child: child)),
      );
}

/// The space to leave around a route so that no pin is hidden by the status
/// bar, the back button or the panel.
EdgeInsets routeMapInsets({
  required Size screen,
  required EdgeInsets safeArea,
  required double panelHeight,
}) {
  const pinHeight = 40.0;
  const sideGap = 48.0;
  const panelGap = 24.0;
  const backButtonHeight = 64.0;
  const backButtonWidth = 84.0;
  const comfortableHeight = 120.0;
  const minimumHeight = 48.0;

  final belowBackButton = safeArea.top + backButtonHeight + pinHeight;
  final bottom = panelHeight + panelGap;
  if (screen.height - bottom - belowBackButton >= comfortableHeight) {
    return EdgeInsets.fromLTRB(sideGap, belowBackButton, sideGap, bottom);
  }
  final top = safeArea.top + pinHeight;
  return EdgeInsets.fromLTRB(
    backButtonWidth,
    top,
    sideGap,
    math.max(0, math.min(bottom, screen.height - top - minimumHeight)),
  );
}

EdgeInsets? routeMapInsetsOf(BuildContext context, GlobalKey panelKey) {
  final panelHeight = panelKey.currentContext?.size?.height;
  if (panelHeight == null || MediaQuery.viewInsetsOf(context).bottom > 0) {
    return null;
  }
  return routeMapInsets(
    screen: MediaQuery.sizeOf(context),
    safeArea: MediaQuery.paddingOf(context),
    panelHeight: panelHeight,
  );
}
