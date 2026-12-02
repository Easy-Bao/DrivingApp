import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';

class const FindingDriverNearestPanel({
  super.key,
  required this.state,
  required this.fare,
  required this.onViewFullProfilePressed,
  required this.onBookDirectPressed,
  required this.onSearchAllDriversPressed,
  required this.onCancelRidePressed,
  this.isCanceling = false,
}) extends StatelessWidget {
  final NearestDriverFound state;
  final double fare;
  final VoidCallback onViewFullProfilePressed;
  final VoidCallback onBookDirectPressed;
  final VoidCallback onSearchAllDriversPressed;
  final VoidCallback onCancelRidePressed;
  final bool isCanceling;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final driver = state.driver;
    return AppBottomSheetContainer(
      showShadow: true,
      padding: const EdgeInsets.fromLTRB(
        AppLayout.pagePadding,
        AppSpacing.sm + 2,
        AppLayout.pagePadding,
        AppSpacing.lg,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLowest,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      LucideIcons.user_round,
                      color: colors.onSurface,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nearest Driver',
                          style: context.textStyles.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          driver.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          driver.vehicleSummary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatPesoAmount(fare),
                        style: context.textStyles.titleMedium?.tabular.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      Text(
                        'Estimated Fare',
                        style: context.textStyles.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              Wrap(
                alignment: WrapAlignment.spaceEvenly,
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xs,
                children: [
                  _metric(
                    context,
                    icon: Icons.star_rounded,
                    label: '${driver.rating.toStringAsFixed(1)} Rating',
                    iconColor: context.semanticColors.rating,
                  ),
                  _metric(
                    context,
                    label:
                        '${DistanceFormatter.fromKilometers(driver.distanceKm)} Away',
                  ),
                  _metric(
                    context,
                    label: driver.hasPassengerOnboard ? 'On Trip' : 'Available',
                    labelColor: driver.hasPassengerOnboard
                        ? context.semanticColors.warning
                        : context.semanticColors.success,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AppResponsiveActionRow(
                primaryLabel: 'Choose Driver',
                secondaryLabel: 'View Profile',
                spacing: 10,
                labelStyle: context.textStyles.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                secondary: OutlinedButton(
                  onPressed: onViewFullProfilePressed,
                  style:
                      OutlinedButton.styleFrom(
                        backgroundColor: colors.surfaceContainerLowest,
                        foregroundColor: colors.onSurface,
                        side: BorderSide(color: colors.outlineVariant),
                        enableFeedback: false,
                        splashFactory: NoSplash.splashFactory,
                        minimumSize: const Size.fromHeight(
                          AppSize.controlHeight,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        textStyle: context.textStyles.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ).copyWith(
                        overlayColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.focused)
                              ? colors.primary.withValues(alpha: 0.12)
                              : Colors.transparent,
                        ),
                      ),
                  child: const Text(
                    'View Profile',
                    textAlign: TextAlign.center,
                  ),
                ),
                primary: FilledButton(
                  onPressed: onBookDirectPressed,
                  style:
                      FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        elevation: 0,
                        enableFeedback: false,
                        splashFactory: NoSplash.splashFactory,
                        minimumSize: const Size.fromHeight(
                          AppSize.controlHeight,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        textStyle: context.textStyles.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ).copyWith(
                        overlayColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.focused)
                              ? colors.onPrimary.withValues(alpha: 0.16)
                              : Colors.transparent,
                        ),
                      ),
                  child: const Text(
                    'Choose Driver',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppResponsiveActionRow(
                reverseInRow: false,
                spacing: AppSpacing.sm,
                stackedSpacing: AppSpacing.xs,
                primaryLabel: 'Compare All Drivers',
                secondaryLabel: 'Cancel Ride',
                primary: TextButton(
                  onPressed: onSearchAllDriversPressed,
                  style:
                      TextButton.styleFrom(
                        foregroundColor: colors.onSurfaceVariant,
                        enableFeedback: false,
                        splashFactory: NoSplash.splashFactory,
                        minimumSize: const Size.fromHeight(
                          AppSize.minimumTouchTarget,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                      ).copyWith(
                        overlayColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.focused)
                              ? colors.primary.withValues(alpha: 0.12)
                              : Colors.transparent,
                        ),
                      ),
                  child: const Text(
                    'Compare All Drivers',
                    textAlign: TextAlign.center,
                  ),
                ),
                secondary: TextButton(
                  onPressed: isCanceling ? null : onCancelRidePressed,
                  style:
                      TextButton.styleFrom(
                        foregroundColor: colors.error,
                        enableFeedback: false,
                        splashFactory: NoSplash.splashFactory,
                        minimumSize: const Size.fromHeight(
                          AppSize.minimumTouchTarget,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                      ).copyWith(
                        overlayColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.focused)
                              ? colors.error.withValues(alpha: 0.12)
                              : Colors.transparent,
                        ),
                      ),
                  child: isCanceling
                      ? SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.error,
                          ),
                        )
                      : const Text('Cancel Ride', textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metric(
    BuildContext context, {
    IconData? icon,
    required String label,
    Color? iconColor,
    Color? labelColor,
  }) {
    final colors = context.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          ExcludeSemantics(
            child: Icon(icon, size: 14, color: iconColor ?? colors.onSurface),
          ),
          const SizedBox(width: 4),
        ],
        Text(
          label,
          style: context.textStyles.labelSmall?.tabular.copyWith(
            fontWeight: FontWeight.w600,
            color: labelColor ?? colors.onSurface,
          ),
        ),
      ],
    );
  }
}
