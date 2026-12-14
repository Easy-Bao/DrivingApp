import 'dart:math' as math;

import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const MapSelectionMarker({super.key}) extends StatelessWidget {
  static const double width = 32;
  static const double height = 38;
  static final Color markerColor = AppTheme.main.colorScheme.onSurface;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Selected map location',
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _MapSelectionMarkerPainter(
            markerColor: context.colorScheme.onSurface,
            shadowColor: context.colorScheme.onSurface.withValues(alpha: 0.26),
            surfaceColor: context.colorScheme.surface,
          ),
        ),
      ),
    );
  }
}

class const _MapSelectionMarkerPainter({
  required this.markerColor,
  required this.shadowColor,
  required this.surfaceColor,
}) extends CustomPainter {
  final Color markerColor;
  final Color shadowColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / MapSelectionMarker.width;
    canvas
      ..save()
      ..scale(scale, scale);

    const center = Offset(16, 16);
    final halo = _teardrop(center, 16, 38);
    final body = _teardrop(center, 13.5, 34.56);
    final hole = Path()..addOval(Rect.fromCircle(center: center, radius: 5));

    canvas
      ..drawShadow(halo, shadowColor, 4, true)
      ..drawPath(halo, Paint()..color = surfaceColor)
      ..drawPath(body, Paint()..color = markerColor)
      ..drawPath(hole, Paint()..color = surfaceColor)
      ..restore();
  }

  Path _teardrop(Offset center, double radius, double tipY) {
    final reach = math.acos(radius / (tipY - center.dy));
    final start = math.pi / 2 + reach;
    return Path()
      ..moveTo(center.dx, tipY)
      ..arcTo(
        Rect.fromCircle(center: center, radius: radius),
        start,
        2 * math.pi - 2 * reach,
        false,
      )
      ..close();
  }

  @override
  bool shouldRepaint(covariant _MapSelectionMarkerPainter oldDelegate) {
    return oldDelegate.markerColor != markerColor ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.surfaceColor != surfaceColor;
  }
}
