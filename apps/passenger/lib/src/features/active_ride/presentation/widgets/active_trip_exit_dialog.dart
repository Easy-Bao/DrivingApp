import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

enum ActiveTripExitAction { keepTracking, minimize, cancel }

class const ActiveTripExitDialog({
  required this.driverName,
  this.canCancel = true,
  super.key,
}) extends StatelessWidget {
  final String driverName;
  final bool canCancel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;
    return Dialog(
      backgroundColor: colors.surfaceContainerLowest,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: AppSpacing.xxl,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Trip in progress',
                  style: textStyles.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Your ride with $driverName is still active.',
                style: textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              FilledButton(
                onPressed: () =>
                    Navigator.pop(context, ActiveTripExitAction.keepTracking),
                style: AppQuietInteraction.filledButtonStyle(context),
                child: const Text('Keep tracking', textAlign: TextAlign.center),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: () =>
                    Navigator.pop(context, ActiveTripExitAction.minimize),
                style: AppQuietInteraction.outlinedButtonStyle(context),
                child: const Text('Go to home', textAlign: TextAlign.center),
              ),
              if (canCancel) ...[
                const SizedBox(height: AppSpacing.xs),
                TextButton(
                  onPressed: () =>
                      Navigator.pop(context, ActiveTripExitAction.cancel),
                  style: AppQuietInteraction.actionTextButtonStyle(
                    context,
                    foregroundColor: colors.error,
                  ),
                  child: const Text('Cancel ride', textAlign: TextAlign.center),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
