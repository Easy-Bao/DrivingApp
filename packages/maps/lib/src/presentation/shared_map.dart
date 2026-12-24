import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:design_system/design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:maps/src/data/datasources/location_service.dart';
import 'package:maps/src/presentation/map_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps one map alive for the whole app and lends it to the page on top.
///
/// The map is prepared in the background once [canWarmUp] is true, so the
/// first page that needs it does not start from an empty map.
class const SharedMapHost({
  super.key,
  required this.child,
  this.canWarmUp = true,
}) extends StatefulWidget {
  final Widget child;
  final bool canWarmUp;

  static const warmUpDelay = Duration(milliseconds: 600);

  @override
  State<SharedMapHost> createState() => _SharedMapHostState();
}

class _SharedMapHostState extends State<SharedMapHost>
    with WidgetsBindingObserver {
  static const _serviceAreaCenter = LatLng(7.8257, 123.437);
  static const _maximumStillPixelRatio = 2.0;

  final _mapKey = GlobalKey();
  final _boundaryKey = GlobalKey();
  final List<_SharedMapViewState> _pages = [];
  _SharedMapViewState? _presenter;
  AppMapView? _parked;
  Timer? _warmUp;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleWarmUp();
  }

  @override
  void didUpdateWidget(SharedMapHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.canWarmUp != oldWidget.canWarmUp) _scheduleWarmUp();
  }

  @override
  void didHaveMemoryPressure() {
    if (WidgetsBinding.instance.framesEnabled) _dropParkedMap();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _scheduleWarmUp();
  }

  @override
  void dispose() {
    _warmUp?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _dropParkedMap() {
    _warmUp?.cancel();
    if (_parked != null) setState(() => _parked = null);
  }

  void _scheduleWarmUp() {
    _warmUp?.cancel();
    if (!_needsWarmUp) return;
    _warmUp = Timer(SharedMapHost.warmUpDelay, () {
      if (!mounted || !_needsWarmUp) return;
      final position = LocationService.lastPosition;
      setState(
        () => _parked = _parkedMap(
          position?.latitude ?? _serviceAreaCenter.latitude,
          position?.longitude ?? _serviceAreaCenter.longitude,
        ),
      );
    });
  }

  bool get _needsWarmUp {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return widget.canWarmUp &&
        MapProvider.canLoadMaps &&
        _presenter == null &&
        _parked == null &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed);
  }

  AppMapView _parkedMap(double latitude, double longitude) => AppMapView(
    latitude: latitude,
    longitude: longitude,
    styleUri: MapProvider.styleUriFor(),
    onMapCreated: null,
    onMapLoaded: null,
    onCameraChanged: null,
    onMapIdle: null,
    interactive: true,
    showUserLocation: false,
  );

  void _show(_SharedMapViewState page) {
    final previous = _presenter;
    if (identical(previous, page)) return;
    if (previous != null && previous.mounted) {
      previous._keepStill(_captureMap());
    }
    _warmUp?.cancel();
    setState(() {
      _presenter = page;
      _parked = null;
    });
    previous?._refresh();
    page._onMapReturned();
  }

  void _request(_SharedMapViewState page) {
    _pages
      ..remove(page)
      ..add(page);
    _show(page);
  }

  void _handBack(_SharedMapViewState page) {
    if (!identical(_presenter, page)) return;
    final next = _pages
        .where((other) => other.mounted && !identical(other, page))
        .lastOrNull;
    if (next != null) _show(next);
  }

  void _release(_SharedMapViewState page) {
    _pages.removeWhere((other) => identical(other, page) || !other.mounted);
    if (!identical(_presenter, page)) return;
    final next = _pages.lastOrNull;
    if (next != null) {
      _show(next);
      return;
    }
    final map = page.widget.map;
    final isMapAlive = _mapKey.currentContext != null;
    setState(() {
      _presenter = null;
      _parked = isMapAlive ? _parkedMap(map.latitude, map.longitude) : null;
    });
    page._refresh();
    _scheduleWarmUp();
  }

  ui.Image? _captureMap() {
    final boundary = _boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;
    try {
      return boundary.toImageSync(
        pixelRatio: math.min(
          MediaQuery.devicePixelRatioOf(context),
          _maximumStillPixelRatio,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Widget _buildMap(AppMapView map, Object session) => KeyedSubtree(
    key: _mapKey,
    child: RepaintBoundary(key: _boundaryKey, child: map.forSession(session)),
  );

  @override
  Widget build(BuildContext context) {
    final parked = _parked;
    return _SharedMapScope(
      host: this,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (parked != null)
            Offstage(
              child: ExcludeFocus(
                child: TickerMode(
                  enabled: false,
                  child: _buildMap(parked, this),
                ),
              ),
            ),
          KeyedSubtree(key: const ValueKey('app'), child: widget.child),
        ],
      ),
    );
  }
}

class const _SharedMapScope({required this.host, required super.child})
    extends InheritedWidget {
  final _SharedMapHostState host;

  @override
  bool updateShouldNotify(_SharedMapScope oldWidget) => host != oldWidget.host;
}

/// Shows [map] with the app's shared map, or with a map of its own when there
/// is no [SharedMapHost] above.
class const SharedMapView({super.key, required this.map})
    extends StatefulWidget {
  final AppMapView map;

  @override
  State<SharedMapView> createState() => _SharedMapViewState();
}

class _SharedMapViewState extends State<SharedMapView> {
  static const _settleDuration = Duration(seconds: 1);

  _SharedMapHostState? _host;
  Animation<double>? _routeAnimation;
  ui.Image? _still;
  Timer? _settle;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (_routeAnimation != animation) {
      _routeAnimation?.removeStatusListener(_onRouteAnimation);
      _routeAnimation = animation?..addStatusListener(_onRouteAnimation);
    }
    final host = context
        .dependOnInheritedWidgetOfExactType<_SharedMapScope>()
        ?.host;
    if (identical(host, _host)) return;
    _host = host;
    _afterFrame(_requestMap);
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteAnimation);
    _settle?.cancel();
    _still?.dispose();
    final host = _host;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (host != null && host.mounted) host._release(this);
    });
    super.dispose();
  }

  void _afterFrame(VoidCallback action) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted && (_host?.mounted ?? false)) action();
      })
      ..ensureVisualUpdate();
  }

  void _requestMap() {
    if (_isLeaving) return;
    _host?._request(this);
  }

  bool get _isLeaving => switch (_routeAnimation?.status) {
    AnimationStatus.reverse || AnimationStatus.dismissed => true,
    _ => false,
  };

  void _onRouteAnimation(AnimationStatus status) {
    switch (status) {
      case AnimationStatus.reverse:
        _afterFrame(() {
          if (_isLeaving) _host?._handBack(this);
        });
      case AnimationStatus.dismissed:
        final phase = SchedulerBinding.instance.schedulerPhase;
        if (phase == SchedulerPhase.persistentCallbacks) {
          _afterFrame(() => _host?._release(this));
        } else if (_host?.mounted ?? false) {
          _host?._release(this);
        }
      case AnimationStatus.forward || AnimationStatus.completed:
        _afterFrame(() {
          if (ModalRoute.of(context)?.isCurrent ?? true) _requestMap();
        });
    }
  }

  void _keepStill(ui.Image? still) {
    _settle?.cancel();
    _still?.dispose();
    _still = still;
  }

  void _onMapReturned() {
    if (_still != null) _settle = Timer(_settleDuration, _dropStill);
    _refresh();
  }

  void _dropStill() {
    _settle?.cancel();
    if (!mounted || _still == null) return;
    setState(() {
      _still?.dispose();
      _still = null;
    });
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final host = _host;
    if (host == null) return widget.map;
    final isPresenting = identical(host._presenter, this);
    final still = _still;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: isPresenting && still != null ? (_) => _dropStill() : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (isPresenting)
            host._buildMap(widget.map, this)
          else
            ColoredBox(color: context.colorScheme.surfaceContainerHighest),
          if (still != null)
            IgnorePointer(
              child: RawImage(image: still, fit: BoxFit.fill),
            ),
        ],
      ),
    );
  }
}
