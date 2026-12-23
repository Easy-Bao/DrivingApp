import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_avatar_button.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_photo.dart';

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
    final semanticColors = context.semanticColors;
    final driver = state.driver;
    final metaStyle = context.textStyles.bodySmall?.tabular.copyWith(
      color: colors.onSurfaceVariant,
    );
    final isOnTrip = driver.hasPassengerOnboard;

    return AppBottomSheetContainer(
      showDragHandle: false,
      showShadow: true,
      padding: const EdgeInsets.fromLTRB(
        AppLayout.pagePadding,
        AppSpacing.xl,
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
                  DriverAvatarButton(
                    driverName: driver.displayName,
                    onPressed: onViewFullProfilePressed,
                    child: DriverPhoto(
                      driverId: driver.id,
                      size: 48,
                      fallback: AppNetworkImage(
                        imageUrl: driver.avatarUrl,
                        width: 48,
                        height: 48,
                        borderRadius: BorderRadius.circular(24),
                        fallbackIcon: AppIcons.account,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nearest driver',
                          style: context.textStyles.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          driver.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.titleMedium?.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          driver.vehicleSummary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: metaStyle,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    formatPesoAmount(fare),
                    style: context.textStyles.titleMedium?.tabular.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text:
                          '${driver.rating.toStringAsFixed(1)} rating · '
                          '${DistanceFormatter.fromKilometers(driver.distanceKm)} away · ',
                    ),
                    TextSpan(
                      text: isOnTrip ? 'On a trip' : 'Available',
                      style: TextStyle(
                        color: isOnTrip
                            ? semanticColors.warning
                            : semanticColors.success,
                        fontWeight: AppFontWeight.strong,
                      ),
                    ),
                  ],
                ),
                style: metaStyle,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppResponsiveActionRow(
                primaryLabel: 'Choose',
                secondaryLabel: 'View profile',
                spacing: 10,
                labelStyle: context.textStyles.labelLarge,
                secondary: OutlinedButton(
                  onPressed: onViewFullProfilePressed,
                  style: AppQuietInteraction.outlinedButtonStyle(context),
                  child: const Text(
                    'View profile',
                    textAlign: TextAlign.center,
                  ),
                ),
                primary: FilledButton(
                  onPressed: onBookDirectPressed,
                  style: AppQuietInteraction.filledButtonStyle(context),
                  child: const Text('Choose', textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppResponsiveActionRow(
                reverseInRow: false,
                spacing: AppSpacing.sm,
                stackedSpacing: AppSpacing.xs,
                primaryLabel: 'See all drivers',
                secondaryLabel: 'Cancel',
                primary: TextButton(
                  onPressed: onSearchAllDriversPressed,
                  style: AppQuietInteraction.actionTextButtonStyle(context),
                  child: const Text(
                    'See all drivers',
                    textAlign: TextAlign.center,
                  ),
                ),
                secondary: TextButton(
                  onPressed: isCanceling ? null : onCancelRidePressed,
                  style: AppQuietInteraction.actionTextButtonStyle(
                    context,
                    foregroundColor: colors.error,
                  ),
                  child: isCanceling
                      ? SizedBox.square(
                          dimension: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.error,
                          ),
                        )
                      : const Text('Cancel', textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
