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

  bool get hasRouteFacts =>
      pickupDistance != null || tripDistance != null || tripDuration != null;
}

class const IncomingRequestTripFactsRow({super.key, required this.facts})
    extends StatelessWidget {
  final IncomingRequestTripFacts facts;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final entries = [
      if (facts.pickupDistance case final value?) ('To pickup', value),
      if (facts.tripDistance case final value?) ('Trip', value),
      if (facts.tripDuration case final value?) ('Time', value),
    ];
    if (entries.isEmpty) return const SizedBox.shrink();

    final divider = VerticalDivider(
      width: 1,
      thickness: 1,
      color: colorScheme.outlineVariant.withValues(alpha: 0.7),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: IntrinsicHeight(
          child: Row(
            children: [
              for (final (index, (label, value)) in entries.indexed) ...[
                if (index > 0) divider,
                Expanded(
                  child: _TripFact(label: label, value: value),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class const _TripFact({required this.label, required this.value})
    extends StatelessWidget {
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyles.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: textStyles.titleMedium?.tabular.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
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
        borderRadius: BorderRadius.circular(AppRadius.pill),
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
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
