import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:material_ui/material_ui.dart';

enum AppSnackBarTone { success, info, warning, error }

class AppSnackBar._() {
  static const Duration defaultDuration = Duration(seconds: 4);
  static const Duration actionDuration = Duration(seconds: 6);

  static void show(
    BuildContext context,
    String message, {
    AppSnackBarTone? tone,
    bool isError = false,
    IconData? icon,
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
    EdgeInsetsGeometry? margin,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger.hideCurrentSnackBar();

    final colorScheme = context.colorScheme;
    final semanticColors = context.semanticColors;
    final resolvedTone =
        tone ?? (isError ? AppSnackBarTone.error : AppSnackBarTone.success);
    final (bgColor, fgColor) = switch (resolvedTone) {
      AppSnackBarTone.success => (
        semanticColors.success,
        semanticColors.onSuccess,
      ),
      AppSnackBarTone.info => (
        colorScheme.inverseSurface,
        colorScheme.onInverseSurface,
      ),
      AppSnackBarTone.warning => (
        semanticColors.warning,
        semanticColors.onWarning,
      ),
      AppSnackBarTone.error => (colorScheme.error, colorScheme.onError),
    };

    final hasAction = actionLabel != null && onAction != null;
    final resolvedDuration =
        duration ?? (hasAction ? actionDuration : defaultDuration);
    final messageText = Text(
      message,
      style: context.textStyles.bodyMedium?.copyWith(
        color: fgColor,
        fontWeight: FontWeight.w600,
      ),
    );

    final snackBar = SnackBar(
      behavior: SnackBarBehavior.floating,
      dismissDirection: DismissDirection.horizontal,
      duration: resolvedDuration,
      margin: margin,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      actionOverflowThreshold: 0.35,
      backgroundColor: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      content: Semantics(
        container: true,
        liveRegion: true,
        child: icon == null
            ? messageText
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: ExcludeSemantics(
                      child: Icon(icon, size: 18, color: fgColor),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: messageText),
                ],
              ),
      ),
      action: hasAction
          ? SnackBarAction(
              label: actionLabel,
              textColor: fgColor,
              onPressed: onAction,
            )
          : null,
    );

    messenger.showSnackBar(snackBar);
  }
}
