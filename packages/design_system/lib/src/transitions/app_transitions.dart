import 'package:design_system/src/tokens/motion.dart';

abstract final class AppTransitions {
  static const Duration pushDuration = AppMotion.route;
  static const Duration pushReverseDuration = AppMotion.routeReverse;
  static const Duration fadeDuration = AppMotion.medium;
  static const Duration fadeReverseDuration = AppMotion.fast;
  static const Duration modalDuration = AppMotion.sheet;
  static const Duration modalReverseDuration = AppMotion.standard;
}
