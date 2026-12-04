import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:material_ui/material_ui.dart';

enum AppSnackBarTone { success, info, warning, error }

/// A native-style floating snack bar for short, transient feedback.
///
/// Every tone uses the platform's inverse surface, like a system snack bar;
/// tone only sets how long the message stays and how it is announced. Prefer
/// visible on-screen state over a snack bar, and keep messages to one line.
class AppSnackBar._() {
  static const Duration defaultDuration = Duration(seconds: 4);
  static const Duration errorDuration = Duration(seconds: 5);
  static const Duration actionDuration = Duration(seconds: 5);

  static void show(
    BuildContext context,
    String message, {
    AppSnackBarTone? tone,
    bool isError = false,
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
    EdgeInsetsGeometry? margin,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final colorScheme = context.colorScheme;
    final resolvedTone =
        tone ?? (isError ? AppSnackBarTone.error : AppSnackBarTone.success);
    final isUrgent =
        resolvedTone == AppSnackBarTone.error ||
        resolvedTone == AppSnackBarTone.warning;
    final hasAction = actionLabel != null && onAction != null;
    final resolvedDuration =
        duration ??
        (hasAction
            ? actionDuration
            : isUrgent
            ? errorDuration
            : defaultDuration);

    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          dismissDirection: DismissDirection.down,
          duration: resolvedDuration,
          persist: false,
          margin: margin,
          elevation: 3,
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacing.lg,
            end: AppSpacing.sm,
          ),
          actionOverflowThreshold: 0.35,
          backgroundColor: colorScheme.inverseSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          content: Semantics(
            container: true,
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.bodyMedium?.copyWith(
                  color: colorScheme.onInverseSurface,
                ),
              ),
            ),
          ),
          action: hasAction
              ? SnackBarAction(
                  label: actionLabel,
                  textColor: colorScheme.inversePrimary,
                  onPressed: onAction,
                )
              : null,
        ),
      );
  }
}
