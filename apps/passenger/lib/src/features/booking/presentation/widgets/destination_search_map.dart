import 'dart:async';
import 'dart:developer' as developer;

import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';

typedef _MapCenter = ({double latitude, double longitude});

final class DestinationSearchMapRetention extends ChangeNotifier {
  final _mapKey = GlobalKey();
  _DestinationSearchMapState? _presenter;
  _MapCenter? _parkedCenter;
  bool _disposed = false;

  bool get isPresenting => _presenter != null;

  Widget _mapAt(_MapCenter center) =>
      _DestinationMapView(key: _mapKey, center: center);

  void _present(_DestinationSearchMapState presenter) {
    if (_disposed || isPresenting) return;
    _presenter = presenter;
    _parkedCenter = null;
    notifyListeners();
  }

  void _release(_DestinationSearchMapState presenter, {_MapCenter? center}) {
    if (_disposed || _presenter != presenter) return;
    _presenter = null;
    _parkedCenter = center;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class const DestinationSearchMapParking({
  super.key,
  required this.retention,
  required this.child,
}) extends StatelessWidget {
  final DestinationSearchMapRetention retention;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: retention,
    child: child,
    builder: (context, child) => Stack(
      fit: StackFit.expand,
      children: [
        if (retention._parkedCenter case final center?)
          Offstage(
            child: ExcludeFocus(
              child: TickerMode(
                enabled: false,
                child: retention._mapAt(center),
              ),
            ),
          ),
        child!,
      ],
    ),
  );
}

class const DestinationSearchMap({
  super.key,
  required this.latitude,
  required this.longitude,
  this.retention,
}) extends StatefulWidget {
  final double latitude;
  final double longitude;
  final DestinationSearchMapRetention? retention;

  @override
  State<DestinationSearchMap> createState() => _DestinationSearchMapState();
}

class _DestinationSearchMapState extends State<DestinationSearchMap> {
  Animation<double>? _routeAnimation;

  _MapCenter get _center =>
      (latitude: widget.latitude, longitude: widget.longitude);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final retention = widget.retention;
    if (retention == null) return;
    final animation = ModalRoute.of(context)?.animation;
    if (_routeAnimation != animation) {
      _routeAnimation?.removeStatusListener(_onRouteAnimation);
      _routeAnimation = animation;
      animation?.addStatusListener(_onRouteAnimation);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !(_routeAnimation?.isDismissed ?? false)) {
        retention._present(this);
      }
    });
  }

  void _onRouteAnimation(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) {
      widget.retention?._release(this, center: _center);
    }
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteAnimation);
    final retention = widget.retention;
    if (retention != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => retention._release(this),
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final retention = widget.retention;
    if (retention == null) return _DestinationMapView(center: _center);
    return ListenableBuilder(
      listenable: retention,
      builder: (context, child) => retention._presenter == this
          ? retention._mapAt(_center)
          : const SizedBox.expand(),
    );
  }
}

class const _DestinationMapView({super.key, required this.center})
    extends StatefulWidget {
  final _MapCenter center;

  @override
  State<_DestinationMapView> createState() => _DestinationMapViewState();
}

class _DestinationMapViewState extends State<_DestinationMapView> {
  late final _initialCenter = widget.center;
  late var _cameraCenter = _initialCenter;
  late final _map = MapProvider.buildMapView(
    latitude: _initialCenter.latitude,
    longitude: _initialCenter.longitude,
    zoom: 14.5,
    onMapCreated: _onMapCreated,
    onMapLoaded: _onMapLoaded,
  );

  AppMapController? _controller;
  MapPointAnnotationManager? _locationMarker;
  bool _mapReady = false;
  int _locationRequest = 0;

  @override
  void didUpdateWidget(_DestinationMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.center != widget.center) unawaited(_showLocation());
  }

  @override
  void dispose() {
    unawaited(MapProvider.clearAnnotations(_locationMarker));
    super.dispose();
  }

  void _onMapCreated(AppMapController controller) {
    _controller = controller;
    _cameraCenter = _initialCenter;
    _locationMarker = null;
    _mapReady = false;
    _locationRequest++;
  }

  void _onMapLoaded() {
    _mapReady = true;
    unawaited(_showLocation());
  }

  Future<void> _showLocation() async {
    final controller = _controller;
    if (!_mapReady || controller == null) return;
    final center = widget.center;
    final request = ++_locationRequest;
    try {
      if (_cameraCenter != center) {
        _cameraCenter = center;
        await MapProvider.moveCamera(
          controller,
          center.latitude,
          center.longitude,
          zoom: 14.5,
          animate: false,
        );
      }
      if (!mounted || request != _locationRequest) return;
      final previousMarker = _locationMarker;
      _locationMarker = null;
      await MapProvider.clearAnnotations(previousMarker);
      if (!mounted || request != _locationRequest) return;
      final marker = await MapProvider.addMarker(
        controller,
        center.latitude,
        center.longitude,
        isOrigin: true,
        color: TripMapMarkerStyle.ownLocation,
      );
      if (mounted && request == _locationRequest) {
        _locationMarker = marker;
      } else {
        await MapProvider.clearAnnotations(marker);
      }
    } catch (error, stackTrace) {
      developer.log(
        'Unable to update the destination search map location.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Widget build(BuildContext context) => _map;
}
