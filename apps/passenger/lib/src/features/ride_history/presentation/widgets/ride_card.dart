import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';
import 'package:passenger/src/features/ride_history/presentation/formatters/ride_history_presenter.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

class ActiveRideCard extends StatelessWidget {
  const ActiveRideCard({
    required this.ride,
    required this.presenter,
    required this.onTap,
    super.key,
  });
  final RideHistory ride;
  final RideHistoryPresenter presenter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final status = RideStatus.fromString(ride.status);
    final destination = presenter.destinationLabel(ride);
    final statusLabel = switch (status) {
      RideStatus.requested => 'Finding a driver',
      RideStatus.accepted => 'Driver confirmed',
      RideStatus.arrived => 'Driver has arrived',
      RideStatus.inTransit => 'Trip in progress',
      _ => 'Active ride',
    };

    return Semantics(
      button: true,
      label: '$statusLabel to $destination',
      child: AppPressable(
        child: Material(
          color: colors.primary,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey<String>('active-ride-${ride.id}'),
            enableFeedback: false,
            splashFactory: NoSplash.splashFactory,
            overlayColor: AppQuietInteraction.focusOverlay(
              colors.onPrimary,
              alpha: 0.16,
            ),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppIconTile(
                        AppIcons.navigation,
                        color: colors.primary,
                        backgroundColor: colors.onPrimary,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          statusLabel,
                          style: context.textStyles.titleSmall?.copyWith(
                            color: colors.onPrimary,
                          ),
                        ),
                      ),
                      Text(
                        presenter.fareLabel(ride),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.titleMedium?.tabular.copyWith(
                          color: colors.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      ExcludeSemantics(
                        child: AppIcon(
                          AppIcons.chevronRight,
                          color: colors.onPrimary.withValues(alpha: 0.72),
                          size: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    destination,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.bodyLarge?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: AppFontWeight.strong,
                    ),
                  ),
                  if (ride.pickup.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'From ${ride.pickup.trim()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.bodySmall?.copyWith(
                        color: colors.onPrimary.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PastRideCard extends StatelessWidget {
  const PastRideCard({
    required this.ride,
    required this.presenter,
    required this.onTap,
    super.key,
  });
  final RideHistory ride;
  final RideHistoryPresenter presenter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final status = RideStatus.fromString(ride.status);
    final isCancelled = status == RideStatus.cancelled;
    final statusLabel = isCancelled ? 'Cancelled' : 'Completed';
    final statusColor = isCancelled
        ? colors.error
        : context.semanticColors.success;
    final destination = presenter.destinationLabel(ride);
    final metadata = [
      if (isCancelled) statusLabel,
      presenter.rideMetadata(ride),
    ].where((value) => value.isNotEmpty).join(' · ');

    return Semantics(
      button: true,
      label: '$statusLabel ride to $destination',
      child: AppPressable(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: ValueKey<String>('past-ride-${ride.id}'),
            borderRadius: BorderRadius.circular(AppRadius.md),
            enableFeedback: false,
            splashFactory: NoSplash.splashFactory,
            overlayColor: AppQuietInteraction.focusOverlay(
              colors.primary,
              alpha: 0.08,
            ),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 68),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Row(
                  children: [
                    AppIconTile(
                      isCancelled ? AppIcons.close : AppIcons.check,
                      color: statusColor,
                      picture: isCancelled
                          ? AppVehiclePicture.cancelled(ride.vehicleType)
                          : AppVehiclePicture.completed(ride.vehicleType),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            destination,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textStyles.bodyLarge?.copyWith(
                              color: colors.onSurface,
                              fontWeight: AppFontWeight.strong,
                            ),
                          ),
                          if (metadata.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              metadata,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textStyles.bodySmall?.tabular
                                  .copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 88),
                      child: Text(
                        presenter.fareLabel(ride),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: context.textStyles.titleSmall?.tabular.copyWith(
                          color: isCancelled
                              ? colors.onSurfaceVariant
                              : colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
