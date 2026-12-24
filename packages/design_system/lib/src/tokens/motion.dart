import 'package:material_ui/material_ui.dart';

class AppMotion._() {
  /// Strong ease-out curve for UI entrances, exits, and micro-interactions.
  static const Curve easeOut = Cubic(0.23, 1.0, 0.32, 1.0);

  /// Strong ease-in-out curve for elements moving or morphing on screen.
  static const Curve easeInOut = Cubic(0.77, 0.0, 0.175, 1.0);

  /// Deceleration curve calibrated for bottom sheets and drawer-like overlays.
  static const Curve drawer = Cubic(0.32, 0.72, 0.0, 1.0);

  /// Reverse curve paired with [easeOut] for Flutter's [CurvedAnimation] and
  /// [AnimatedSwitcher.switchOutCurve] (evaluated directly as t: 1 -> 0).
  static const Curve easeOutReverse = FlippedCurve(easeOut);

  /// Reverse curve paired with [drawer] for sheet dismissals.
  static const Curve drawerReverse = FlippedCurve(drawer);

  static const Duration press = Duration(milliseconds: 140);
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 220);
  static const Duration standard = Duration(milliseconds: 260);
  static const Duration route = Duration(milliseconds: 300);
  static const Duration routeReverse = Duration(milliseconds: 240);
  static const Duration sheet = Duration(milliseconds: 320);
  static const Duration count = Duration(milliseconds: 700);
  static const Duration scene = Duration(milliseconds: 900);

  static const double pressScale = 0.97;
  static const double enterScale = 0.94;
  static const double subtleScale = 0.92;

  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration resolveDuration(BuildContext context, Duration duration) =>
      reduceMotion(context) ? Duration.zero : duration;
}
