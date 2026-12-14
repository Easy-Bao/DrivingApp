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

    final halo = Path()
      ..moveTo(6, 0)
      ..lineTo(26, 0)
      ..lineTo(32, 6)
      ..lineTo(32, 23)
      ..lineTo(16, 38)
      ..lineTo(0, 23)
      ..lineTo(0, 6)
      ..close();
    final body = Path()
      ..moveTo(7.04, 2.5)
      ..lineTo(24.96, 2.5)
      ..lineTo(29.5, 7.04)
      ..lineTo(29.5, 21.92)
      ..lineTo(16, 34.57)
      ..lineTo(2.5, 21.92)
      ..lineTo(2.5, 7.04)
      ..close();
    final diamond = Path()
      ..moveTo(16, 8)
      ..lineTo(22, 14)
      ..lineTo(16, 20)
      ..lineTo(10, 14)
      ..close();

    canvas
      ..drawShadow(halo, shadowColor, 4, true)
      ..drawPath(halo, Paint()..color = surfaceColor)
      ..drawPath(body, Paint()..color = markerColor)
      ..drawPath(diamond, Paint()..color = surfaceColor)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _MapSelectionMarkerPainter oldDelegate) {
    return oldDelegate.markerColor != markerColor ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.surfaceColor != surfaceColor;
  }
}
