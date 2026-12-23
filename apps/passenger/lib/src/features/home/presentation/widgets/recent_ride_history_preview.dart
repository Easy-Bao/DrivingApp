import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

class const RecentRideHistoryPreview({
  required this.rides,
  required this.onRideTap,
  super.key,
}) extends StatelessWidget {
  final List<RideHistory> rides;
  final ValueChanged<RideHistory> onRideTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return ListView.separated(
      padding: const EdgeInsets.only(
        bottom: AppFloatingTabBar.height + AppSpacing.xxxl,
      ),
      physics: const BouncingScrollPhysics(),
      itemCount: rides.length,
      separatorBuilder: (_, _) => Divider(
        height: 1,
        indent: 60,
        color: colors.outlineVariant.withValues(alpha: 0.7),
      ),
      itemBuilder: (context, index) {
        final ride = rides[index];
        final vehicleType = ride.vehicleType.trim();
        final price = ride.price.trim();
        final subtitle = vehicleType.isEmpty
            ? ride.driverName.trim()
            : vehicleType;

        return Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => onRideTap(ride),
            borderRadius: BorderRadius.circular(AppRadius.md),
            enableFeedback: false,
            splashFactory: NoSplash.splashFactory,
            overlayColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? colors.primary.withValues(alpha: 0.08)
                  : Colors.transparent,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Row(
                children: [
                  AppIconTile(
                    AppIcons.pin,
                    picture:
                        RideStatus.fromString(ride.status) ==
                            RideStatus.cancelled
                        ? AppVehiclePicture.cancelled(ride.vehicleType)
                        : AppVehiclePicture.completed(ride.vehicleType),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ride.destination.isEmpty
                              ? 'Destination unavailable'
                              : ride.destination,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.bodyLarge?.copyWith(
                            fontWeight: AppFontWeight.strong,
                            color: colors.onSurface,
                          ),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textStyles.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (price.isNotEmpty) ...[
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      price,
                      style: context.textStyles.titleSmall?.tabular.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
