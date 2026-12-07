import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

enum GuestHelpAction { resetPassword, termsOfService }

Future<GuestHelpAction?> showGuestHelpBottomSheet(BuildContext context) {
  return showModalBottomSheet<GuestHelpAction>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    showDragHandle: false,
    barrierColor: context.colorScheme.onSurface.withValues(alpha: 0.54),
    useSafeArea: true,
    sheetAnimationStyle: AnimationStyle(
      duration: AppMotion.resolveDuration(context, AppMotion.sheet),
      reverseDuration: AppMotion.resolveDuration(
        context,
        AppMotion.routeReverse,
      ),
      curve: AppMotion.drawer,
      reverseCurve: AppMotion.drawerReverse,
    ),
    builder: (_) => const GuestHelpBottomSheet(),
  );
}

class const GuestHelpBottomSheet({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;

    return AppBottomSheetContainer(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.md,
        AppSpacing.xxl,
        AppSpacing.xxl,
      ),
      child: Flexible(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Need help?',
                            style: textStyles.titleLarge?.copyWith(
                              fontSize: 18,
                              color: colors.onSurface,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Recover your account or review EasyRide terms.',
                          style: textStyles.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    key: const ValueKey<String>('guest-help-close'),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    style: AppQuietInteraction.iconButtonStyle(
                      colors,
                      foregroundColor: colors.onSurfaceVariant,
                    ),
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Divider(
                height: 1,
                thickness: 1,
                color: colors.outlineVariant.withValues(alpha: 0.7),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppSettingsNavigationTile(
                icon: LucideIcons.lock,
                title: 'Reset password',
                subtitle: 'Recover access to an existing account',
                onTap: () =>
                    Navigator.of(context).pop(GuestHelpAction.resetPassword),
              ),
              Divider(
                height: 1,
                thickness: 1,
                indent: 52,
                color: colors.outlineVariant.withValues(alpha: 0.65),
              ),
              AppSettingsNavigationTile(
                icon: LucideIcons.file_text,
                title: 'Terms of Service',
                subtitle: 'Rides, payments, and account policies',
                onTap: () =>
                    Navigator.of(context).pop(GuestHelpAction.termsOfService),
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                key: const ValueKey<String>('guest-help-emergency-notice'),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          LucideIcons.circle_alert,
                          size: 16,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Not for emergencies. If you need urgent assistance, contact your local emergency services directly.',
                        style: textStyles.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
