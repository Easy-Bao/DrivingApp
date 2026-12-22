import 'package:design_system/src/tokens/palette.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppShadow {
  static const List<BoxShadow> control = [
    BoxShadow(color: AppPalette.keyShadow, blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(
      color: AppPalette.ambientShadow,
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> floating = [
    BoxShadow(color: AppPalette.keyShadow, blurRadius: 6, offset: Offset(0, 2)),
    BoxShadow(
      color: AppPalette.ambientShadow,
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> sheet = [
    BoxShadow(
      color: AppPalette.keyShadow,
      blurRadius: 8,
      offset: Offset(0, -2),
    ),
    BoxShadow(
      color: AppPalette.ambientShadow,
      blurRadius: 20,
      offset: Offset(0, -6),
    ),
  ];
}
