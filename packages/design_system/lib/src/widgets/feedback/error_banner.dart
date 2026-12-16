import 'package:design_system/src/theme/quiet_button_style.dart';
import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/size.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/feedback/network_status_scope.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:material_ui/material_ui.dart';

class const AppErrorBanner({
  super.key,
  required this.message,
  this.onRetry,
  this.onDismiss,
}) extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    if (AppNetworkStatusScope.isUnavailableOf(context)) {
      return const SizedBox.shrink();
    }

    final scheme = context.colorScheme;
    return Semantics(
      container: true,
      liveRegion: true,
      label: message,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onErrorContainer),
                ),
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(width: AppSpacing.sm),
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  minimumSize: const Size.square(AppSize.minimumTouchTarget),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  foregroundColor: scheme.onErrorContainer,
                  enableFeedback: false,
                  splashFactory: NoSplash.splashFactory,
                  textStyle: context.textStyles.labelLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: const Text('Retry'),
              ),
            ],
            if (onDismiss != null) ...[
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                onPressed: onDismiss,
                tooltip: 'Dismiss',
                style: AppQuietInteraction.iconButtonStyle(
                  scheme,
                  foregroundColor: scheme.onErrorContainer,
                  overlayBaseColor: scheme.onErrorContainer,
                ),
                icon: AppIcon(
                  AppIcons.close,
                  size: 18,
                  color: scheme.onErrorContainer,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
