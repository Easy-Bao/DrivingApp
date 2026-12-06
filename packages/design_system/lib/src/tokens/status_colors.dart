import 'package:material_ui/material_ui.dart';

// Text colors keep at least 4.5:1 contrast on every light surface, and the
// rating color, used for star icons, keeps at least 3:1.
abstract final class AppStatusColors {
  static const success = Color(0xFF1F7A53);
  static const warning = Color(0xFFB45309);
  static const error = Color(0xFFC42F2F);
  static const info = Color(0xFF336DB3);
  static const rating = Color(0xFFB57600);
}
