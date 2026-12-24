import 'dart:async';
import 'dart:developer' as dev;

import 'package:design_system/design_system.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;
import 'package:maps/src/domain/entities/place.dart';
import 'package:maps/src/presentation/annotation_service.dart';
import 'package:maps/src/presentation/camera_service.dart';
import 'package:maps/src/presentation/map_poi.dart';
import 'package:maps/src/presentation/map_stage.dart';
import 'package:maps/src/presentation/map_status_views.dart';
import 'package:material_ui/material_ui.dart' hide Route;

class AppMapView extends StatefulWidget {
  const AppMapView({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.styleUri,
    required this.onMapCreated,
    required this.onMapLoaded,
    required this.onCameraChanged,
    required this.onMapIdle,
    required this.interactive,
    required this.showUserLocation,
    this.zoom = 14.0,
    this.padding,
    this.onUserGesture,
    this.onPoiTap,
    this.session,
  });

  final double latitude;
  final double longitude;
  final double zoom;
  final String styleUri;
  final void Function(AppMapController controller)? onMapCreated;
  final VoidCallback? onMapLoaded;
  final void Function(AppMapController controller)? onCameraChanged;
  final void Function(AppMapController controller)? onMapIdle;
  final bool interactive;
  final bool showUserLocation;
  final EdgeInsets? padding;
  final VoidCallback? onUserGesture;
  final ValueChanged<Place>? onPoiTap;

  /// Who is using the map. When this changes, the map is cleared and started
  /// again for the new user without loading a new one.
  final Object? session;

  AppMapView forSession(Object session) => AppMapView(
    latitude: latitude,
    longitude: longitude,
    zoom: zoom,
    styleUri: styleUri,
    onMapCreated: onMapCreated,
    onMapLoaded: onMapLoaded,
    onCameraChanged: onCameraChanged,
    onMapIdle: onMapIdle,
    interactive: interactive,
    showUserLocation: showUserLocation,
    padding: padding,
    onUserGesture: onUserGesture,
    onPoiTap: onPoiTap,
    session: session,
  );

  @override
  State<AppMapView> createState() => _AppMapViewState();
}

class _AppMapViewState extends State<AppMapView> {
  AppMapController? _mapController;
  mapbox.CameraViewportState? _createdViewport;
  bool _sessionStarted = true;
  bool _listensForPoiTaps = false;
  bool _styleLoaded = false;
  bool _hasStyledFrame = false;
  bool _mapLoaded = false;
  bool _mapLoadFailed = false;
  bool _chromeHidden = false;
  bool _isOffline = false;
  Future<void>? _hidingChrome;
  (String, int)? _preparingMap;
  int _mapGeneration = 0;
  final List<StreamSubscription<Object?>> _gestureSubscriptions = [];

  bool get _chromeReady => _mapController == null || _chromeHidden;

  bool get _hasMap => (_hasStyledFrame || _mapLoaded) && _chromeReady;

  bool get _mapVisible => _hasMap && _sessionStarted;

  bool _isCurrentMap((String, int) identity) =>
      mounted && identity == (widget.styleUri, _mapGeneration);

  void _cancelGestureSubscriptions() {
    for (final subscription in _gestureSubscriptions) {
      unawaited(subscription.cancel());
    }
    _gestureSubscriptions.clear();
  }

  void _listenForUserGestures(mapbox.MapboxMap controller) {
    _cancelGestureSubscriptions();
    if (widget.onUserGesture == null) return;
    final gestures = controller.gestures;
    for (final events in [
      gestures.pan.gestureEvents,
      gestures.zoom.gestureEvents,
      gestures.rotate.gestureEvents,
      gestures.pitch.gestureEvents,
    ]) {
      _gestureSubscriptions.add(
        events.listen((_) => widget.onUserGesture?.call()),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasOffline = _isOffline;
    _isOffline = AppNetworkStatusScope.isUnavailableOf(context);
    if (wasOffline && !_isOffline && _mapLoadFailed) _resetMap();
  }

  void _updateStage() {
    final stage = MapStage.maybeOf(context);
    if (stage == null || stage.isMapMissing.value == _mapLoadFailed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && stage.mounted) stage.isMapMissing.value = _mapLoadFailed;
    });
  }

  @override
  void dispose() {
    _cancelGestureSubscriptions();
    super.dispose();
  }

  void _resetMap() {
    _cancelGestureSubscriptions();
    _mapController = null;
    _createdViewport = null;
    _sessionStarted = true;
    _listensForPoiTaps = false;
    _styleLoaded = false;
    _hasStyledFrame = false;
    _mapLoaded = false;
    _mapLoadFailed = false;
    _chromeHidden = false;
    _hidingChrome = null;
    _preparingMap = null;
    _mapGeneration++;
  }

  @override
  void didUpdateWidget(AppMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.styleUri != oldWidget.styleUri) {
      _resetMap();
      return;
    }

    if (widget.session != oldWidget.session) {
      _handOver();
      return;
    }

    final controller = _mapController;
    if (controller == null) return;
    if (widget.interactive != oldWidget.interactive) {
      unawaited(_applyGestureSettings(controller.native, widget.interactive));
    }
    if (widget.showUserLocation != oldWidget.showUserLocation) {
      unawaited(
        _applyUserLocationSettings(controller.native, widget.showUserLocation),
      );
    }
  }

  void _handOver() {
    if (_mapLoadFailed) {
      _resetMap();
      return;
    }
    final previous = _mapController;
    if (previous == null) return;
    unawaited(MapAnnotationService.releaseMap(previous));
    final controller = AppMapController(previous.native);
    _mapController = controller;
    _sessionStarted = false;
    unawaited(_startSession(controller));
  }

  Future<void> _startSession(AppMapController controller) async {
    final native = controller.native;
    try {
      await native.cancelCameraAnimation();
      await native.setCamera(
        mapbox.CameraOptions(
          center: _center,
          zoom: widget.zoom,
          padding: _cameraPadding,
          bearing: 0,
          pitch: 0,
        ),
      );
    } catch (error) {
      dev.log('Unable to place the map camera.', name: 'maps', error: error);
    }
    if (!mounted || !identical(_mapController, controller)) return;
    unawaited(_applyGestureSettings(native, widget.interactive));
    unawaited(_applyUserLocationSettings(native, widget.showUserLocation));
    _listenForUserGestures(native);
    _listenForPoiTaps(native);
    setState(() => _sessionStarted = true);
    widget.onMapCreated?.call(controller);
    if (_mapLoaded) widget.onMapLoaded?.call();
  }

  mapbox.Point get _center => mapbox.Point(
    coordinates: mapbox.Position(widget.longitude, widget.latitude),
  );

  mapbox.MbxEdgeInsets get _cameraPadding {
    final padding = widget.padding ?? EdgeInsets.zero;
    return mapbox.MbxEdgeInsets(
      top: padding.top,
      left: padding.left,
      bottom: padding.bottom,
      right: padding.right,
    );
  }

  Future<void> _hideMapChrome(AppMapController controller) async {
    await Future.wait([
      controller.native.logo.updateSettings(
        mapbox.LogoSettings(enabled: false),
      ),
      controller.native.attribution.updateSettings(
        mapbox.AttributionSettings(enabled: false),
      ),
      controller.native.scaleBar.updateSettings(
        mapbox.ScaleBarSettings(enabled: false),
      ),
      controller.native.compass.updateSettings(
        mapbox.CompassSettings(enabled: false),
      ),
    ]);
  }

  void _listenForPoiTaps(mapbox.MapboxMap controller) {
    final listens = widget.onPoiTap != null;
    if (listens == _listensForPoiTaps) return;
    _listensForPoiTaps = listens;
    for (final layerId in mapPoiLayerIds) {
      if (!listens) {
        controller.removeInteraction('app-poi-tap-$layerId');
        continue;
      }
      controller.addInteraction(
        mapbox.TapInteraction(
          mapbox.FeaturesetDescriptor(layerId: layerId),
          _onPoiTapped,
        ),
        interactionID: 'app-poi-tap-$layerId',
      );
    }
  }

  void _onPoiTapped(
    mapbox.TypedFeaturesetFeature<mapbox.FeaturesetDescriptor> feature,
    mapbox.MapContentGestureContext context,
  ) {
    final onPoiTap = widget.onPoiTap;
    if (!mounted || onPoiTap == null) return;
    final tapped = context.point.coordinates;
    final place = placeFromMapPoi(
      properties: feature.properties,
      geometry: feature.geometry,
      featureId: feature.id?.id,
      tappedPoint: (
        latitude: tapped.lat.toDouble(),
        longitude: tapped.lng.toDouble(),
      ),
    );
    if (place != null) onPoiTap(place);
  }

  Future<void> _hideChromeForMap(
    AppMapController controller,
    (String, int) identity,
  ) async {
    if (!_isCurrentMap(identity) || _chromeHidden) return;
    try {
      await (_hidingChrome ??= _hideMapChrome(controller));
    } catch (_) {
      if (_isCurrentMap(identity)) _hidingChrome = null;
      rethrow;
    }
    if (!_isCurrentMap(identity)) return;
    _hidingChrome = null;
    if (!_chromeHidden) {
      if (_hasStyledFrame || _mapLoaded) {
        setState(() => _chromeHidden = true);
      } else {
        _chromeHidden = true;
      }
    }
  }

  Future<void> _applyGestureSettings(
    mapbox.MapboxMap controller,
    bool interactive,
  ) {
    return controller.gestures.updateSettings(
      mapbox.GesturesSettings(
        scrollEnabled: interactive,
        rotateEnabled: interactive,
        pitchEnabled: interactive,
        doubleTapToZoomInEnabled: interactive,
        quickZoomEnabled: interactive,
      ),
    );
  }

  Future<void> _applyUserLocationSettings(
    mapbox.MapboxMap controller,
    bool enabled,
  ) {
    return controller.location.updateSettings(
      mapbox.LocationComponentSettings(
        enabled: enabled,
        pulsingEnabled: false,
        showAccuracyRing: false,
      ),
    );
  }

  Future<void> _finishLoading((String, int) identity) async {
    if (!_isCurrentMap(identity) || _mapLoaded || _preparingMap == identity) {
      return;
    }
    _preparingMap = identity;
    try {
      final controller = _mapController;
      if (controller != null) {
        await _hideChromeForMap(controller, identity);
      }
      if (!_isCurrentMap(identity)) return;
      setState(() {
        _mapLoaded = true;
        _mapLoadFailed = false;
      });
      if (_sessionStarted) widget.onMapLoaded?.call();
    } catch (_) {
      if (_isCurrentMap(identity) && !_hasMap) {
        setState(() => _mapLoadFailed = true);
      }
    } finally {
      if (_preparingMap == identity) _preparingMap = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    _updateStage();
    final mapIdentity = (widget.styleUri, _mapGeneration);
    final viewport =
        _createdViewport ??
        mapbox.CameraViewportState(
          center: _center,
          zoom: widget.zoom,
          padding: widget.padding,
        );
    final map = mapbox.MapWidget(
      key: ValueKey(mapIdentity),
      // ignore: experimental_member_use
      androidHostingMode: mapbox.AndroidPlatformViewHostingMode.TLHC_HC,
      textureView: true,
      styleUri: widget.styleUri,
      viewport: viewport,
      onStyleLoadedListener: (_) {
        if (_isCurrentMap(mapIdentity)) _styleLoaded = true;
      },
      onRenderFrameFinishedListener: (_) {
        if (!_isCurrentMap(mapIdentity) || !_styleLoaded || _hasStyledFrame) {
          return;
        }
        setState(() {
          _hasStyledFrame = true;
          _mapLoadFailed = false;
        });
      },
      onMapLoadedListener: (_) => unawaited(_finishLoading(mapIdentity)),
      onMapLoadErrorListener: (_) {
        if (!_isCurrentMap(mapIdentity) || _hasMap || _mapLoadFailed) {
          return;
        }
        setState(() => _mapLoadFailed = true);
      },
      onCameraChangeListener: (_) {
        final currentController = _mapController;
        if (currentController != null && _sessionStarted) {
          widget.onCameraChanged?.call(currentController);
        }
      },
      onMapIdleListener: (_) {
        final currentController = _mapController;
        if (currentController != null && _sessionStarted) {
          widget.onMapIdle?.call(currentController);
        }
      },
      onMapCreated: (controller) {
        if (!_isCurrentMap(mapIdentity)) {
          return;
        }

        final currentController = AppMapController(controller);
        _mapController = currentController;
        _createdViewport = viewport;
        unawaited(
          _hideChromeForMap(
            currentController,
            mapIdentity,
          ).catchError((Object _) {}),
        );

        if (!widget.interactive) {
          unawaited(_applyGestureSettings(controller, false));
        }

        _listenForUserGestures(controller);
        _listenForPoiTaps(controller);
        if (widget.showUserLocation) {
          unawaited(_applyUserLocationSettings(controller, true));
        }
        widget.onMapCreated?.call(currentController);
      },
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        map,
        if (!_mapVisible)
          ColoredBox(
            color: context.colorScheme.surfaceContainerHighest,
            child: _hasMap
                ? null
                : Semantics(
                    liveRegion: true,
                    child: AnimatedSwitcher(
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.fast,
                      ),
                      switchInCurve: AppMotion.easeOut,
                      switchOutCurve: AppMotion.easeOutReverse,
                      child: _mapLoadFailed
                          ? MapUnavailableView(
                              onRetry: () => setState(_resetMap),
                            )
                          : const MapLoadingView(),
                    ),
                  ),
          ),
      ],
    );
  }
}
