import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/src/presentation/marker_style_and_motion.dart';
import 'package:material_ui/material_ui.dart';

class MarkerBitmapRenderer._() {
  static const _markerImageCacheCapacity = 32;
  static final LinkedHashMap<String, Uint8List> _markerImageCache =
      LinkedHashMap();

  static String cacheKey(Color color, {String? label, String? vehicleType}) {
    final vehicle = AppVehiclePicture.assetName(vehicleType);
    if (vehicle != null) return 'vehicle_$vehicle';
    final cacheLabel = label == null || label.trim().isEmpty ? '' : label;
    return '${color.toARGB32()}_$cacheLabel';
  }

  static Future<Uint8List> getOrRender(
    Color color, {
    String? label,
    String? vehicleType,
  }) async {
    final key = cacheKey(color, label: label, vehicleType: vehicleType);
    final cachedImage = _markerImageCache.remove(key);
    if (cachedImage != null) {
      _markerImageCache[key] = cachedImage;
      return cachedImage;
    }

    final image = await traceTimelineStage(
      'maps.marker.rasterize_png',
      () async =>
          await _renderVehicleImage(vehicleType) ??
          await _renderMarkerImage(color, label: label),
    );
    if (_markerImageCache.length >= _markerImageCacheCapacity) {
      _markerImageCache.remove(_markerImageCache.keys.first);
    }
    _markerImageCache[key] = image;
    return image;
  }

  static Future<Uint8List?> _renderVehicleImage(String? vehicleType) async {
    final vehicle = await AppVehiclePicture.load(vehicleType);
    if (vehicle == null) return null;
    try {
      final pixelRatio =
          ui.PlatformDispatcher.instance.views.firstOrNull?.devicePixelRatio ??
          1;
      final outline = 1.5 * pixelRatio;
      final width = TripMapMarkerStyle.vehicleWidth * pixelRatio;
      final scale = (width - outline * 2) / vehicle.size.width;
      final height = vehicle.size.height * scale + outline * 2;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      void drawVehicle() => canvas
        ..save()
        ..translate(outline, outline)
        ..scale(scale)
        ..drawPicture(vehicle.picture)
        ..restore();

      canvas.saveLayer(
        null,
        Paint()
          ..imageFilter = ui.ImageFilter.dilate(
            radiusX: outline,
            radiusY: outline,
          )
          ..colorFilter = const ColorFilter.mode(
            TripMapMarkerStyle.markerSurface,
            BlendMode.srcIn,
          ),
      );
      drawVehicle();
      canvas.restore();
      drawVehicle();
      return await _encodePictureAsPng(
        recorder.endRecording(),
        width: width.ceil(),
        height: height.ceil(),
      );
    } finally {
      vehicle.picture.dispose();
    }
  }

  static Future<Uint8List> _renderMarkerImage(
    Color color, {
    String? label,
  }) async {
    if (label == null || label.trim().isEmpty) {
      return _createPinImage(color);
    }

    const width = 360.0;
    const height = 104.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final background = Paint()..color = TripMapMarkerStyle.markerSurface;
    final shadow = Paint()
      ..color = TripMapMarkerStyle.labelForeground.withValues(alpha: 0.12);
    final cardRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(8, 8, width - 16, 78),
      const Radius.circular(22),
    );
    canvas.drawRRect(cardRect.shift(const Offset(0, 6)), shadow);
    canvas.drawRRect(cardRect, background);
    final pointer = Path()
      ..moveTo(width / 2 - 14, 84)
      ..lineTo(width / 2, height - 4)
      ..lineTo(width / 2 + 14, 84)
      ..close();
    canvas.drawPath(pointer, background);

    canvas.drawCircle(const Offset(48, 47), 20, Paint()..color = color);
    canvas.drawCircle(
      const Offset(48, 47),
      8,
      Paint()..color = TripMapMarkerStyle.markerSurface,
    );

    final lines = label.split('\n');
    _drawLabelText(
      canvas,
      lines.first,
      const Offset(82, 25),
      width: 250,
      fontSize: 23,
      fontWeight: AppFontWeight.strong,
      color: TripMapMarkerStyle.labelForeground,
    );
    if (lines.length > 1) {
      _drawLabelText(
        canvas,
        lines.skip(1).join(' '),
        const Offset(82, 55),
        width: 250,
        fontSize: 18,
        fontWeight: AppFontWeight.regular,
        color: AppPalette.gray600,
        tabularFigures: true,
      );
    }

    return _encodePictureAsPng(
      recorder.endRecording(),
      width: width.toInt(),
      height: height.toInt(),
    );
  }

  static void _drawLabelText(
    Canvas canvas,
    String text,
    Offset offset, {
    required double width,
    required double fontSize,
    required FontWeight fontWeight,
    required Color color,
    bool tabularFigures = false,
  }) {
    final paragraphBuilder =
        ui.ParagraphBuilder(ui.ParagraphStyle(maxLines: 1, ellipsis: '…'))
          ..pushStyle(
            ui.TextStyle(
              color: color,
              fontFamily: AppTypography.resolvedFontFamily,
              fontSize: fontSize,
              fontWeight: fontWeight,
              fontFeatures: tabularFigures
                  ? const [ui.FontFeature.tabularFigures()]
                  : null,
            ),
          )
          ..addText(text);
    final paragraph = paragraphBuilder.build()
      ..layout(ui.ParagraphConstraints(width: width));
    canvas.drawParagraph(paragraph, offset);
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
