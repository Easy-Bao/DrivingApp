import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/src/presentation/marker_style_and_motion.dart';
import 'package:material_ui/material_ui.dart';

/// The marker images shown on maps. Each one is drawn on first use, at the
/// pixel ratio of the screen, and then shared by every marker that shows it.
class MapMarkerCache._() {
  static const _capacity = 32;
  static final LinkedHashMap<String, Future<Uint8List>> _images =
      LinkedHashMap();

  static String keyFor(Color color, {String? vehicleType}) {
    final vehicle = AppVehiclePicture.assetName(vehicleType);
    if (vehicle != null) return 'vehicle_$vehicle@$_pixelRatio';
    return 'pin_${color.toARGB32()}';
  }

  static Future<Uint8List> imageFor(Color color, {String? vehicleType}) async {
    final key = keyFor(color, vehicleType: vehicleType);
    final image = _images.remove(key) ?? _draw(color, vehicleType: vehicleType);
    _images[key] = image;
    if (_images.length > _capacity) {
      unawaited(_images.remove(_images.keys.first));
    }
    try {
      return await image;
    } catch (_) {
      if (identical(_images[key], image)) unawaited(_images.remove(key));
      rethrow;
    }
  }

  @visibleForTesting
  static void clear() => _images.clear();

  static double get _pixelRatio =>
      WidgetsBinding
          .instance
          .platformDispatcher
          .views
          .firstOrNull
          ?.devicePixelRatio ??
      1;

  static Future<Uint8List> _draw(Color color, {String? vehicleType}) =>
      traceTimelineStage(
        'maps.marker.rasterize_png',
        () async =>
            await _createVehicleImage(vehicleType) ??
            await _createPinImage(color),
      );

  static Future<Uint8List?> _createVehicleImage(String? vehicleType) async {
    final size = TripMapMarkerStyle.vehicleSize * _pixelRatio;
    final vehicle = await AppVehiclePicture.loadMapMarker(vehicleType);
    if (vehicle == null) return null;
    try {
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..scale(size / vehicle.size.longestSide)
        ..drawPicture(vehicle.picture);
      return await _encodePictureAsPng(
        recorder.endRecording(),
        width: size.ceil(),
        height: size.ceil(),
      );
    } finally {
      vehicle.picture.dispose();
    }
  }

  static Future<Uint8List> _createPinImage(Color color) async {
    const width = 64.0;
    const height = 68.0;
    const center = Offset(width / 2, 30);
    const haloRadius = 26.0;
    const tipReach = haloRadius * 1.375;
    const inset = 4.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final halo = _teardrop(center, haloRadius, center.dy + tipReach);
    final body = _teardrop(
      center,
      haloRadius - inset,
      center.dy + tipReach - inset * tipReach / haloRadius,
    );

    canvas
      ..drawShadow(
        halo,
        TripMapMarkerStyle.labelForeground.withValues(alpha: 0.26),
        5,
        true,
      )
      ..drawPath(halo, Paint()..color = TripMapMarkerStyle.markerSurface)
      ..drawPath(body, Paint()..color = color)
      ..drawCircle(
        center,
        8,
        Paint()..color = TripMapMarkerStyle.markerSurface,
      );
    return _encodePictureAsPng(
      recorder.endRecording(),
      width: width.toInt(),
      height: height.toInt(),
    );
  }

  static Path _teardrop(Offset center, double radius, double tipY) {
    final reach = math.acos(radius / (tipY - center.dy));
    return Path()
      ..moveTo(center.dx, tipY)
      ..arcTo(
        Rect.fromCircle(center: center, radius: radius),
        math.pi / 2 + reach,
        2 * math.pi - 2 * reach,
        false,
      )
      ..close();
  }

  static Future<Uint8List> _encodePictureAsPng(
    ui.Picture picture, {
    required int width,
    required int height,
  }) async {
    ui.Image? image;
    try {
      image = await picture.toImage(width, height);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) {
        throw StateError('Failed to encode marker image as PNG.');
      }
      return bytes.buffer.asUint8List();
    } finally {
      image?.dispose();
      picture.dispose();
    }
  }
}
