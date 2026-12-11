import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;
import 'package:maps/src/domain/entities/place.dart';
import 'package:maps/src/presentation/camera_service.dart';
import 'package:maps/src/presentation/map_poi.dart';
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

  @override
  State<AppMapView> createState() => _AppMapViewState();
}

class _AppMapViewState extends State<AppMapView> {
  AppMapController? _mapController;
  bool _styleLoaded = false;
  bool _hasStyledFrame = false;
  bool _mapLoaded = false;
  bool _mapLoadFailed = false;
  bool _chromeHidden = false;
  Future<void>? _hidingChrome;
  (String, int)? _preparingMap;
  int _mapGeneration = 0;
  final List<StreamSubscription<Object?>> _gestureSubscriptions = [];

  bool get _chromeReady => _mapController == null || _chromeHidden;

  bool get _mapVisible => (_hasStyledFrame || _mapLoaded) && _chromeReady;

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
  void dispose() {
    _cancelGestureSubscriptions();
    super.dispose();
  }

  void _resetMap() {
    _cancelGestureSubscriptions();
    _mapController = null;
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
    if (widget.onPoiTap == null) return;
    for (final layerId in mapPoiLayerIds) {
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
      widget.onMapLoaded?.call();
    } catch (_) {
      if (_isCurrentMap(identity) && !_mapVisible) {
        setState(() => _mapLoadFailed = true);
      }
    } finally {
      if (_preparingMap == identity) _preparingMap = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapIdentity = (widget.styleUri, _mapGeneration);
    final map = mapbox.MapWidget(
      key: ValueKey(mapIdentity),
      // ignore: experimental_member_use
      androidHostingMode: mapbox.AndroidPlatformViewHostingMode.TLHC_HC,
      textureView: true,
      styleUri: widget.styleUri,
      viewport: mapbox.CameraViewportState(
        center: mapbox.Point(
          coordinates: mapbox.Position(widget.longitude, widget.latitude),
        ),
        zoom: widget.zoom,
        padding: widget.padding,
      ),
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
        if (!_isCurrentMap(mapIdentity) || _mapVisible || _mapLoadFailed) {
          return;
        }
        setState(() => _mapLoadFailed = true);
      },
      onCameraChangeListener: (_) {
        final currentController = _mapController;
        if (currentController != null) {
          widget.onCameraChanged?.call(currentController);
        }
      },
      onMapIdleListener: (_) {
        final currentController = _mapController;
        if (currentController != null) {
          widget.onMapIdle?.call(currentController);
        }
      },
      onMapCreated: (controller) {
        if (!_isCurrentMap(mapIdentity)) {
          return;
        }

        final currentController = AppMapController(controller);
        _mapController = currentController;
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
            child: Center(
              child: Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: AnimatedSwitcher(
                    duration: AppMotion.resolveDuration(
                      context,
                      AppMotion.fast,
                    ),
                    switchInCurve: AppMotion.easeOut,
                    switchOutCurve: AppMotion.easeOutReverse,
                    child: _mapLoadFailed
                        ? Column(
                            key: const ValueKey<bool>(true),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'The map couldn’t load. Please try again.',
                                textAlign: TextAlign.center,
                                style: context.textStyles.bodyMedium?.copyWith(
                                  color: context.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              FilledButton(
                                onPressed: () => setState(_resetMap),
                                child: const Text('Retry'),
                              ),
                            ],
                          )
                        : Column(
                            key: const ValueKey<bool>(false),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const ExcludeSemantics(
                                child: SizedBox.square(
                                  dimension: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'Loading map…',
                                style: context.textStyles.bodyMedium?.copyWith(
                                  color: context.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
