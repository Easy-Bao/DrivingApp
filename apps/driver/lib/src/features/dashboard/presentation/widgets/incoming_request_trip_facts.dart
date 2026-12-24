import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

final class const IncomingRequestTripFacts({
  this.pickupDistance,
  this.tripDistance,
  this.tripDuration,
  this.discount,
}) {
  final String? pickupDistance;
  final String? tripDistance;
  final String? tripDuration;
  final String? discount;

  String? get trip {
    final parts = [?tripDistance, ?tripDuration];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

class const IncomingRequestRoute({
  super.key,
  required this.pickup,
  required this.dropoff,
  required this.facts,
}) extends StatelessWidget {
  final String pickup;
  final String dropoff;
  final IncomingRequestTripFacts facts;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppRadius.lg),
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          _RouteStop(
            isPickup: true,
            label: 'Pickup',
            name: pickup,
            detail: switch (facts.pickupDistance) {
              final distance? => '$distance away',
              null => null,
            },
          ),
          _RouteStop(
            isPickup: false,
            label: 'Drop off',
            name: dropoff,
            detail: facts.trip,
          ),
        ],
      ),
    ),
  );
}

class const _RouteStop({
  required this.isPickup,
  required this.label,
  required this.name,
  required this.detail,
}) extends StatelessWidget {
  final bool isPickup;
  final String label;
  final String name;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return MergeSemantics(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                RouteStopMarker(isPickup: isPickup),
                if (isPickup)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      color: colorScheme.outline,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isPickup ? AppSpacing.xl : 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: AppSpacing.md,
                      children: [
                        Text(
                          label,
                          style: textStyles.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (detail case final detail?)
                          Text(
                            detail,
                            style: textStyles.bodyMedium?.tabular.copyWith(
                              color: colorScheme.onSurface,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textStyles.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const IncomingRequestNote({super.key, required this.note})
    extends StatelessWidget {
  final String note;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Passenger note',
              style: textStyles.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              note,
              style: textStyles.bodyLarge?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const IncomingRequestDiscountNotice({super.key, required this.discount})
    extends StatelessWidget {
  final String discount;

  @override
  Widget build(BuildContext context) {
    final semanticColors = context.semanticColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: semanticColors.warningContainer,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + 2,
        ),
        child: Text(
          '$discount discount · Check ID at pickup',
          style: context.textStyles.labelMedium?.copyWith(
            color: semanticColors.onWarningContainer,
          ),
        ),
      ),
    );
  }
}
