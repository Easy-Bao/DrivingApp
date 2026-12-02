import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/size.dart';
import 'package:material_ui/material_ui.dart';

/// Shared interaction helpers for quiet hairline controls that suppress noisy
/// touch splashes while preserving accessible keyboard focus rings.
class AppQuietInteraction._() {
  static WidgetStateProperty<Color> focusOverlay(
    Color color, {
    double alpha = 0.12,
  }) {
    return WidgetStateProperty.resolveWith<Color>(
      (states) => states.contains(WidgetState.focused)
          ? color.withValues(alpha: alpha)
          : Colors.transparent,
    );
  }

  static ButtonStyle iconButtonStyle(
    ColorScheme colorScheme, {
    Color? foregroundColor,
    Color? overlayBaseColor,
    double focusAlpha = 0.12,
    OutlinedBorder? shape,
    EdgeInsetsGeometry? padding,
  }) {
    return IconButton.styleFrom(
      foregroundColor: foregroundColor ?? colorScheme.onSurface,
      shape: shape,
      padding: padding,
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
    ).copyWith(
      overlayColor: focusOverlay(
        overlayBaseColor ?? colorScheme.primary,
        alpha: focusAlpha,
      ),
    );
  }

  static ButtonStyle textButtonStyle(
    ColorScheme colorScheme, {
    Color? foregroundColor,
    EdgeInsetsGeometry? padding,
    AlignmentGeometry? alignment,
  }) {
    return TextButton.styleFrom(
      foregroundColor: foregroundColor ?? colorScheme.onSurface,
      disabledForegroundColor: colorScheme.onSurfaceVariant.withValues(
        alpha: 0.42,
      ),
      padding: padding,
      alignment: alignment,
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
    ).copyWith(overlayColor: focusOverlay(colorScheme.primary));
  }

  static ButtonStyle filledButtonStyle(BuildContext context) {
    final colors = context.colorScheme;
    return FilledButton.styleFrom(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      disabledBackgroundColor: colors.surfaceContainerHighest,
      disabledForegroundColor: colors.onSurfaceVariant.withValues(alpha: 0.45),
      elevation: 0,
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
      minimumSize: const Size.fromHeight(AppSize.controlHeight),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      textStyle: context.textStyles.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ).copyWith(overlayColor: focusOverlay(colors.onPrimary, alpha: 0.16));
  }

  static ButtonStyle outlinedButtonStyle(
    BuildContext context, {
    Color? foregroundColor,
  }) {
    final colors = context.colorScheme;
    final foreground = foregroundColor ?? colors.onSurface;
    return OutlinedButton.styleFrom(
      backgroundColor: colors.surfaceContainerLowest,
      foregroundColor: foreground,
      side: BorderSide(
        color: foregroundColor == null
            ? colors.outlineVariant
            : foreground.withValues(alpha: 0.45),
      ),
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
      minimumSize: const Size.fromHeight(AppSize.controlHeight),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      textStyle: context.textStyles.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ).copyWith(overlayColor: focusOverlay(foregroundColor ?? colors.primary));
  }

  static ButtonStyle actionTextButtonStyle(
    BuildContext context, {
    Color? foregroundColor,
    bool expand = true,
  }) {
    final colors = context.colorScheme;
    return TextButton.styleFrom(
      foregroundColor: foregroundColor ?? colors.onSurfaceVariant,
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
      minimumSize: expand
          ? const Size.fromHeight(AppSize.minimumTouchTarget)
          : const Size(AppSize.minimumTouchTarget, AppSize.minimumTouchTarget),
      textStyle: context.textStyles.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ).copyWith(overlayColor: focusOverlay(foregroundColor ?? colors.primary));
  }
}
