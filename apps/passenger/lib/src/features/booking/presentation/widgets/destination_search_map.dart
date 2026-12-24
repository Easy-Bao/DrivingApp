import 'dart:async';
import 'dart:developer' as developer;

import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';

class const DestinationSearchMap({
  super.key,
  required this.latitude,
  required this.longitude,
}) extends StatefulWidget {
  final double latitude;
  final double longitude;

  @override
  State<DestinationSearchMap> createState() => _DestinationSearchMapState();
}

class _DestinationSearchMapState extends State<DestinationSearchMap> {
  late final _initialCenter = _center;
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

  ({double latitude, double longitude}) get _center =>
      (latitude: widget.latitude, longitude: widget.longitude);

  @override
  void didUpdateWidget(DestinationSearchMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude) {
      unawaited(_showLocation());
    }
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
    final center = _center;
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
