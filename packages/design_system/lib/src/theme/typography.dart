import 'package:material_ui/material_ui.dart';

/// The weights Product Sans is bundled with. Anything in between is drawn as
/// one of these two, so 500 looks regular while 600 looks bold.
abstract final class AppFontWeight {
  static const regular = FontWeight.w400;
  static const strong = FontWeight.w700;
}

abstract final class AppTypography {
  static const String fontFamily = 'ProductSans';
  static const List<String> fontFamilyFallback = ['PesoSign'];
  static const String fontPackage = 'design_system';
  static const String resolvedFontFamily = 'packages/$fontPackage/$fontFamily';

  static const textTheme = TextTheme(
    displayLarge: TextStyle(
      fontSize: 32,
      fontWeight: AppFontWeight.strong,
      height: 1.15,
      letterSpacing: -0.5,
    ),
    displayMedium: TextStyle(
      fontSize: 32,
      fontWeight: AppFontWeight.strong,
      height: 1.15,
      letterSpacing: -0.4,
    ),
    displaySmall: TextStyle(
      fontSize: 28,
      fontWeight: AppFontWeight.strong,
      height: 1.18,
      letterSpacing: -0.3,
    ),
    headlineLarge: TextStyle(
      fontSize: 32,
      fontWeight: AppFontWeight.strong,
      height: 1.20,
      letterSpacing: -0.3,
    ),
    headlineMedium: TextStyle(
      fontSize: 24,
      fontWeight: AppFontWeight.strong,
      height: 1.22,
      letterSpacing: -0.25,
    ),
    headlineSmall: TextStyle(
      fontSize: 22,
      fontWeight: AppFontWeight.strong,
      height: 1.24,
      letterSpacing: -0.2,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: AppFontWeight.strong,
      height: 1.25,
      letterSpacing: -0.1,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: AppFontWeight.strong,
      height: 1.30,
      letterSpacing: -0.05,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: AppFontWeight.strong,
      height: 1.32,
      letterSpacing: 0.0,
    ),
    bodyLarge: TextStyle(
      fontSize: 16,
      fontWeight: AppFontWeight.regular,
      height: 1.48,
      letterSpacing: 0.0,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: AppFontWeight.regular,
      height: 1.46,
      letterSpacing: 0.0,
    ),
    bodySmall: TextStyle(
      fontSize: 13,
      fontWeight: AppFontWeight.regular,
      height: 1.42,
      letterSpacing: 0.0,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: AppFontWeight.strong,
      height: 1.25,
      letterSpacing: 0.2,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: AppFontWeight.regular,
      height: 1.25,
      letterSpacing: 0.35,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      fontWeight: AppFontWeight.regular,
      height: 1.20,
      letterSpacing: 0.5,
    ),
  );
}

extension TextStyleExtensions on TextStyle {
  TextStyle get tabular => copyWith(
    fontFeatures: [...?fontFeatures, const FontFeature.tabularFigures()],
  );
}
