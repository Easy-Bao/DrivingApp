import 'package:design_system/src/theme/quiet_button_style.dart';
import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/inputs/select_field.dart';
import 'package:design_system/src/widgets/layout/bottom_sheet_container.dart';
import 'package:design_system/src/widgets/layout/responsive_action_row.dart';
import 'package:material_ui/material_ui.dart';

/// Reasons accepted by the emergency stop command, keyed by their API value.
const Map<String, String> appEmergencyStopReasons = {
  'threat_or_violence': 'Threat or violence',
  'medical_emergency': 'Medical emergency',
  'accident': 'Accident',
  'vehicle_breakdown': 'Vehicle breakdown',
  'road_hazard': 'Road hazard',
  'police_or_disaster': 'Police or disaster',
};

/// Asks for the reason and confirmation before an active trip is ended for
/// safety. Returns the selected reason, or null when the trip continues.
Future<String?> showAppEmergencyStopSheet(
  BuildContext context, {
  VoidCallback? onCallEmergencyServices,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (_) =>
        AppEmergencyStopSheet(onCallEmergencyServices: onCallEmergencyServices),
  );
}

class const AppEmergencyStopSheet({super.key, this.onCallEmergencyServices})
    extends StatefulWidget {
  final VoidCallback? onCallEmergencyServices;

  @override
  State<AppEmergencyStopSheet> createState() => _AppEmergencyStopSheetState();
}

class _AppEmergencyStopSheetState extends State<AppEmergencyStopSheet> {
  String? _reason;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final onCall = widget.onCallEmergencyServices;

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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'End trip for safety?',
              style: context.textStyles.titleLarge?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'The trip ends right away and the incident is recorded.',
              style: context.textStyles.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppSelectField<String>.anchored(
              key: const ValueKey('emergency-stop-reason'),
              value: _reason,
              menuTitle: 'What happened?',
              decoration: const InputDecoration(
                labelText: 'What happened?',
                hintText: 'Select a reason',
              ),
              options: [
                for (final entry in appEmergencyStopReasons.entries)
                  AppSelectOption<String>(value: entry.key, label: entry.value),
              ],
              onChanged: (value) => setState(() => _reason = value),
            ),
            if (onCall != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                key: const ValueKey('emergency-stop-call'),
                style:
                    AppQuietInteraction.outlinedButtonStyle(
                      context,
                      foregroundColor: colors.error,
                    ).copyWith(
                      textStyle: WidgetStatePropertyAll(
                        context.textStyles.labelLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                onPressed: onCall,
                child: const Text('Call 911'),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            AppResponsiveActionRow(
              primaryLabel: 'End trip',
              secondaryLabel: 'Keep trip',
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
                child: const Text('Keep trip', textAlign: TextAlign.center),
              ),
              primary: FilledButton(
                key: const ValueKey('emergency-stop-confirm'),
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
                onPressed: _reason == null
                    ? null
                    : () => Navigator.pop(context, _reason),
                child: const Text('End trip', textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
