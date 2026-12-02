import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

ButtonStyle bookingPrimaryButtonStyle(BuildContext context) {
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
  ).copyWith(
    overlayColor: AppQuietInteraction.focusOverlay(
      colors.onPrimary,
      alpha: 0.16,
    ),
  );
}

ButtonStyle bookingOutlinedButtonStyle(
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
  ).copyWith(
    overlayColor: AppQuietInteraction.focusOverlay(
      foregroundColor ?? colors.primary,
    ),
  );
}

ButtonStyle bookingTextButtonStyle(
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
  ).copyWith(
    overlayColor: AppQuietInteraction.focusOverlay(
      foregroundColor ?? colors.primary,
    ),
  );
}
