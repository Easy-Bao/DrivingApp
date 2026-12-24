import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/domain/entities/driver.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_avatar_button.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_photo.dart';

class const NearbyDriverChoice({
  super.key,
  required this.driver,
  required this.hasSeats,
  required this.isSelected,
  required this.onSelected,
  this.onViewProfile,
}) extends StatelessWidget {
  final Driver driver;
  final bool hasSeats;
  final bool isSelected;
  final VoidCallback? onSelected;
  final VoidCallback? onViewProfile;

  static const _largeText = 1.3;
  static const _vehicleWidth = 36.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final radius = BorderRadius.circular(AppRadius.md);
    final onTap = hasSeats ? onSelected : null;
    final onBoard = seatsPerDriver - driver.seatsLeft;
    final titleStyle = context.textStyles.titleSmall?.tabular.copyWith(
      color: hasSeats ? colors.onSurface : colors.onSurfaceVariant,
    );
    final detailStyle = context.textStyles.bodySmall?.tabular.copyWith(
      color: colors.onSurfaceVariant,
    );
    final seatsNote = hasSeats
        ? 'on board'
        : switch (driver.seatsLeft) {
            0 => 'No seats left',
            1 => '1 seat left',
            final seats => '$seats seats left',
          };
    final stacksSeats = MediaQuery.textScalerOf(context).scale(1) > _largeText;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: onTap != null,
      label: hasSeats
          ? 'Select ${driver.displayName}'
          : '${driver.displayName} unavailable',
      child: Material(
        color: isSelected ? colors.surfaceContainerHighest : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: isSelected
              ? BorderSide(color: colors.primary, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          overlayColor: AppQuietInteraction.focusOverlay(
            colors.primary,
            alpha: 0.08,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                DriverAvatarButton(
                  driverName: driver.displayName,
                  onPressed: onViewProfile,
                  child: SizedBox.square(
                    dimension: AppSize.minimumTouchTarget,
                    child: Center(
                      child: DriverPhoto(
                        driverId: driver.id,
                        size: 40,
                        fallback: AppNetworkImage(
                          imageUrl: driver.avatarUrl,
                          width: 40,
                          height: 40,
                          borderRadius: BorderRadius.circular(20),
                          fallbackIcon: AppIcons.account,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        driver.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle,
                      ),
                      Text(
                        '${DistanceFormatter.fromKilometers(driver.distanceKm)} away',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: detailStyle,
                      ),
                      if (stacksSeats)
                        Text(
                          '$onBoard/$seatsPerDriver $seatsNote',
                          style: detailStyle,
                        ),
                    ],
                  ),
                ),
                if (!stacksSeats) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$onBoard/$seatsPerDriver',
                        semanticsLabel: '$onBoard of $seatsPerDriver',
                        style: titleStyle,
                      ),
                      Text(seatsNote, style: detailStyle),
                    ],
                  ),
                ],
                const SizedBox(width: AppSpacing.md),
                SizedBox(
                  width: _vehicleWidth,
                  child: Opacity(
                    opacity: hasSeats ? 1 : 0.4,
                    child: AppVehiclePicture.of(
                      driver.vehicleType,
                      width: _vehicleWidth,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
