import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class TripCancellationDialog extends StatefulWidget {
  const TripCancellationDialog({super.key});

  static const Map<String, String> cancellationReasons = {
    'passenger_changed_mind': 'Changed my mind',
    'driver_taking_too_long': 'Driver is taking too long',
    'found_another_ride': 'Found another ride',
    'wrong_pickup_location': 'Wrong pickup location',
    'driver_asked_to_cancel': 'Driver asked to cancel',
    'driver_no_show': 'Driver did not arrive',
  };

  static const cancellationNotice =
      'Free for 2 minutes after a driver accepts. After that, 3 cancellations '
      'in a day pause booking for 30 minutes.';

  @override
  State<TripCancellationDialog> createState() => _TripCancellationDialogState();
}

class _TripCancellationDialogState extends State<TripCancellationDialog> {
  String? _selectedReason;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    return AppBottomSheetContainer(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm + 2,
        AppSpacing.xl,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Cancel ride?',
                style: context.textStyles.titleLarge?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: colors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Tell us why you are canceling.',
              style: context.textStyles.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppSelectField<String>.anchored(
              key: const ValueKey('cancellation-reason-dropdown'),
              value: _selectedReason,
              menuTitle: 'Reason',
              decoration: const InputDecoration(
                labelText: 'Reason',
                hintText: 'Select a reason',
              ),
              options: [
                for (final entry
                    in TripCancellationDialog.cancellationReasons.entries)
                  AppSelectOption<String>(value: entry.key, label: entry.value),
              ],
              onChanged: (value) => setState(() => _selectedReason = value),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              TripCancellationDialog.cancellationNotice,
              key: const ValueKey('cancellation-notice'),
              style: context.textStyles.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppResponsiveActionRow(
              primaryLabel: 'Cancel ride',
              secondaryLabel: 'Keep ride',
              labelStyle: context.textStyles.labelLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
              secondary: OutlinedButton(
                style: AppQuietInteraction.outlinedButtonStyle(context)
                    .copyWith(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: WidgetStatePropertyAll(
                        context.textStyles.labelLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Keep ride', textAlign: TextAlign.center),
              ),
              primary: FilledButton(
                key: const ValueKey('confirm-cancel-ride-button'),
                style: AppQuietInteraction.filledButtonStyle(context).copyWith(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: WidgetStatePropertyAll(
                    context.textStyles.labelLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.disabled)
                        ? colors.surfaceContainerHighest
                        : colors.error,
                  ),
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.disabled)
                        ? colors.onSurfaceVariant.withValues(alpha: 0.38)
                        : colors.onError,
                  ),
                  overlayColor: AppQuietInteraction.focusOverlay(
                    colors.onError,
                    alpha: 0.16,
                  ),
                ),
                onPressed: _selectedReason == null
                    ? null
                    : () => Navigator.pop(context, _selectedReason),
                child: const Text('Cancel ride', textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<String?> showTripCancellationSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    sheetAnimationStyle: AnimationStyle(
      duration: AppMotion.resolveDuration(context, AppMotion.sheet),
      reverseDuration: AppMotion.resolveDuration(
        context,
        AppMotion.routeReverse,
      ),
      curve: AppMotion.drawer,
      reverseCurve: AppMotion.drawerReverse,
    ),
    builder: (_) => const TripCancellationDialog(),
  );
}
