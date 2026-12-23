import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/motion.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/size.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/transitions/page_transition.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:design_system/src/widgets/layout/responsive_action_row.dart';
import 'package:material_ui/material_ui.dart';

enum AppConfirmDialogTone { neutral, info, warning, destructive, success }

Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  Key? confirmButtonKey,
  Key? cancelButtonKey,
  IconData? icon,
  Widget? picture,
  AppConfirmDialogTone tone = AppConfirmDialogTone.neutral,
  bool isDestructive = false,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
}) async {
  final reduceMotion = AppMotion.reduceMotion(context);
  final themes = InheritedTheme.capture(
    from: context,
    to: Navigator.of(context, rootNavigator: useRootNavigator).context,
  );
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: context.colorScheme.scrim,
    useRootNavigator: useRootNavigator,
    transitionDuration: reduceMotion ? Duration.zero : AppMotion.medium,
    pageBuilder: (dialogContext, _, _) => themes.wrap(
      SafeArea(
        child: AppConfirmDialog(
          title: title,
          message: message,
          confirmLabel: confirmLabel,
          cancelLabel: cancelLabel,
          confirmButtonKey: confirmButtonKey,
          cancelButtonKey: cancelButtonKey,
          icon: icon,
          picture: picture,
          tone: tone,
          isDestructive: isDestructive,
          canPop: barrierDismissible,
          onConfirm: () => Navigator.of(dialogContext).pop(true),
          onCancel: cancelLabel != null
              ? () => Navigator.of(dialogContext).pop(false)
              : null,
        ),
      ),
    ),
    transitionBuilder: (dialogContext, animation, _, child) {
      if (AppMotion.reduceMotion(dialogContext)) return child;
      final curved = cachedRouteTransitionCurve(animation);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: AppMotion.enterScale,
            end: 1.0,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
  return result ?? false;
}

class const AppConfirmDialog({
  super.key,
  required this.title,
  required this.message,
  required this.confirmLabel,
  required this.onConfirm,
  this.cancelLabel,
  this.onCancel,
  this.confirmButtonKey,
  this.cancelButtonKey,
  this.icon,
  this.picture,
  this.tone = AppConfirmDialogTone.neutral,
  this.isDestructive = false,
  this.canPop = true,
}) extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final VoidCallback onConfirm;
  final String? cancelLabel;
  final VoidCallback? onCancel;
  final Key? confirmButtonKey;
  final Key? cancelButtonKey;
  final IconData? icon;
  final Widget? picture;
  final AppConfirmDialogTone tone;
  final bool isDestructive;
  final bool canPop;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final semanticColors = context.semanticColors;
    final textStyles = context.textStyles;

    final (badgeBg, badgeFg) = switch (tone) {
      AppConfirmDialogTone.neutral => (
        colors.surfaceContainerHighest,
        colors.onSurface,
      ),
      AppConfirmDialogTone.info => (
        semanticColors.infoContainer,
        semanticColors.onInfoContainer,
      ),
      AppConfirmDialogTone.warning => (
        semanticColors.warningContainer,
        semanticColors.onWarningContainer,
      ),
      AppConfirmDialogTone.destructive => (
        colors.errorContainer,
        colors.onErrorContainer,
      ),
      AppConfirmDialogTone.success => (
        semanticColors.successContainer,
        semanticColors.onSuccessContainer,
      ),
    };

    final buttonTextStyle = textStyles.labelLarge;

    final confirmButton = FilledButton(
      key: confirmButtonKey,
      onPressed: onConfirm,
      style: FilledButton.styleFrom(
        minimumSize: const Size(
          AppSize.minimumTouchTarget,
          AppSize.minimumTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        backgroundColor: isDestructive ? colors.error : colors.primary,
        foregroundColor: isDestructive ? colors.onError : colors.onPrimary,
        textStyle: buttonTextStyle,
        elevation: 0,
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      child: Text(confirmLabel, textAlign: TextAlign.center),
    );

    final cancelButton = cancelLabel == null
        ? null
        : OutlinedButton(
            key: cancelButtonKey,
            onPressed: onCancel ?? () => Navigator.of(context).pop(false),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(
                AppSize.minimumTouchTarget,
                AppSize.minimumTouchTarget,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              foregroundColor: colors.onSurface,
              textStyle: buttonTextStyle,
              side: BorderSide(color: colors.outlineVariant),
              enableFeedback: false,
              splashFactory: NoSplash.splashFactory,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
            child: Text(cancelLabel!, textAlign: TextAlign.center),
          );

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: textStyles.titleLarge?.copyWith(
              fontSize: 18,
              color: colors.onSurface,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          message,
          style: textStyles.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.45,
          ),
        ),
      ],
    );

    return PopScope(
      canPop: canPop,
      child: Dialog(
        backgroundColor: colors.surfaceContainerLowest,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.xxl,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (picture == null && icon != null) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ExcludeSemantics(
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        alignment: Alignment.center,
                        child: AppIcon(icon!, size: 22, color: badgeFg),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (picture case final picture?)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: heading),
                      const SizedBox(width: AppSpacing.md),
                      ExcludeSemantics(child: picture),
                    ],
                  )
                else
                  heading,
                const SizedBox(height: AppSpacing.xl),
                if (cancelButton == null)
                  confirmButton
                else
                  AppResponsiveActionRow(
                    primary: confirmButton,
                    secondary: cancelButton,
                    primaryLabel: confirmLabel,
                    secondaryLabel: cancelLabel!,
                    labelStyle: buttonTextStyle,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
