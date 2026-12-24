import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class ActiveBookingsList extends StatelessWidget {
  const ActiveBookingsList({
    super.key,
    required this.rides,
    required this.onOpen,
    this.openingRideId,
    this.errorMessage,
    this.onRetry,
  });

  final List<RideSnapshot> rides;
  final ValueChanged<String> onOpen;
  final String? openingRideId;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final people = rides.fold(
      0,
      (people, ride) => people + ride.passengerCount,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(
            'Active bookings',
            trailing: Text(
              '$people of $seatsPerDriver seats',
              style: textStyles.bodyMedium?.tabular.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Open a booking to manage pickup or drop-off.',
            style: textStyles.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: AppIcon(
                      AppIcons.alertCircle,
                      size: 16,
                      color: colorScheme.error,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      errorMessage!,
                      style: textStyles.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onRetry,
                    style:
                        TextButton.styleFrom(
                          foregroundColor: colorScheme.onSurface,
                          enableFeedback: false,
                          splashFactory: NoSplash.splashFactory,
                        ).copyWith(
                          overlayColor: WidgetStateProperty.resolveWith((
                            states,
                          ) {
                            if (states.contains(WidgetState.focused)) {
                              return colorScheme.primary.withValues(
                                alpha: 0.12,
                              );
                            }
                            return Colors.transparent;
                          }),
                        ),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          for (var index = 0; index < rides.length; index++) ...[
            _ActiveBookingRow(
              ride: rides[index],
              isOpening: openingRideId == rides[index].id,
              onTap: openingRideId == null
                  ? () => onOpen(rides[index].id)
                  : null,
            ),
            if (index != rides.length - 1) const Divider(height: 1, indent: 60),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class const _ActiveBookingRow({
  required this.ride,
  required this.isOpening,
  required this.onTap,
}) extends StatelessWidget {
  final RideSnapshot ride;
  final bool isOpening;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final isInTransit = ride.status == 'in_transit';
    final statusLabel = switch (ride.status) {
      'in_transit' => 'Onboard',
      'arrived' => 'Waiting at pickup',
      _ => 'Awaiting pickup',
    };
    final destination = isInTransit ? ride.dropoffName : ride.pickupName;
    final passengerName = ride.passengerName ?? 'Passenger';
    final people = passengerCountLabel(ride.passengerCount);

    return Semantics(
      button: true,
      label: '$passengerName. $people. $statusLabel. $destination',
      child: InkWell(
        key: ValueKey<String>('driver-active-booking-${ride.id}'),
        onTap: onTap,
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.focused)) {
            return colorScheme.primary.withValues(alpha: 0.12);
          }
          return Colors.transparent;
        }),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSize.minimumTouchTarget + 20,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                AppIconTile(
                  isInTransit ? AppIcons.navigation : AppIcons.pin,
                  color: isInTransit
                      ? context.semanticColors.onSuccessContainer
                      : null,
                  backgroundColor: isInTransit
                      ? context.semanticColors.successContainer
                      : null,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        passengerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textStyles.bodyLarge?.copyWith(
                          fontWeight: AppFontWeight.strong,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$statusLabel · $people\n$destination',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textStyles.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                if (isOpening)
                  SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.onSurface,
                    ),
                  )
                else
                  ExcludeSemantics(
                    child: AppIcon(
                      AppIcons.chevronRight,
                      size: 17,
                      color: colorScheme.onSurfaceVariant,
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
