import 'package:design_system/design_system.dart';
import 'package:driver/src/features/performance/domain/entities/performance_stats.dart';
import 'package:material_ui/material_ui.dart';

class const PerformanceRatingSummary({super.key, required this.stats})
    extends StatelessWidget {
  final PerformanceStats stats;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final ratingCount = stats.ratingDistribution.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    final hasRating = stats.averageRating > 0;
    final rating = hasRating ? stats.averageRating.toStringAsFixed(1) : '—';
    final caption = !hasRating
        ? 'No ratings yet'
        : ratingCount == 0
        ? 'Your average rating'
        : ratingCount == 1
        ? 'From 1 rating'
        : 'From $ratingCount ratings';

    return Semantics(
      container: true,
      label: hasRating ? 'Rating $rating out of 5. $caption' : caption,
      excludeSemantics: true,
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  rating,
                  style: textStyles.displayLarge?.tabular.copyWith(
                    fontSize: 44,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -1.2,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                AppIcon(
                  AppIcons.starFilled,
                  size: 28,
                  color: context.semanticColors.rating,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: textStyles.bodyMedium?.tabular.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class const PerformanceTripStats({super.key, required this.stats})
    extends StatelessWidget {
  final PerformanceStats stats;

  @override
  Widget build(BuildContext context) {
    final standing = stats.standing;
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final completion = standing.completionRatePercent.round();
    final tiles = [
      _StatTile(label: 'Completed', value: '${stats.completedTrips}'),
      _StatTile(label: 'Completion', value: '$completion%'),
      _StatTile(
        label: 'You cancelled',
        value: '${standing.driverFaultCancellations}',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle('Trips'),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final stacked =
                constraints.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(14) > 20;
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, tile) in tiles.indexed) ...[
                    if (index > 0) const SizedBox(height: AppSpacing.sm),
                    tile,
                  ],
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, tile) in tiles.indexed) ...[
                    if (index > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(child: tile),
                  ],
                ],
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          label: 'Completion',
          value: '$completion%',
          child: LinearProgressIndicator(
            value: (standing.completionRatePercent / 100).clamp(0, 1),
            minHeight: 6,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            color: colorScheme.primary,
            backgroundColor: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          standing.settledTrips == 0
              ? 'Finish your first trip to see your completion.'
              : 'Completion is the share of your trips that were finished.',
          style: textStyles.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        if (standing.pendingReviewCancellations > 0) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            standing.pendingReviewCancellations == 1
                ? '1 cancellation is being reviewed.'
                : '${standing.pendingReviewCancellations} cancellations are being reviewed.',
            style: textStyles.bodySmall?.tabular.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Cleared cancellations do not count against you and refund any '
            'penalty.',
            style: textStyles.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

class const _StatTile({required this.label, required this.value})
    extends StatelessWidget {
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: textStyles.headlineSmall?.tabular.copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: -0.4,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              style: textStyles.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const PerformanceRatingBreakdown({super.key, required this.stats})
    extends StatelessWidget {
  final PerformanceStats stats;

  @override
  Widget build(BuildContext context) {
    final distribution = stats.ratingDistribution;
    final total = distribution.fold<int>(0, (sum, count) => sum + count);
    if (total == 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle('Ratings'),
        const SizedBox(height: AppSpacing.md),
        for (var index = distribution.length - 1; index >= 0; index--)
          Padding(
            padding: EdgeInsets.only(bottom: index == 0 ? 0 : AppSpacing.sm),
            child: _RatingRow(
              stars: index + 1,
              count: distribution[index],
              fraction: distribution[index] / total,
            ),
          ),
      ],
    );
  }
}

class const _SectionTitle(this.text) extends StatelessWidget {
  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: context.textStyles.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: context.colorScheme.onSurface,
        ),
      ),
    );
  }
}

class const _RatingRow({
  required this.stars,
  required this.count,
  required this.fraction,
}) extends StatelessWidget {
  final int stars;
  final int count;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textScaler = MediaQuery.textScalerOf(context);
    final labelWidth = textScaler.scale(28).clamp(28.0, 64.0);
    final countWidth = textScaler.scale(32).clamp(32.0, 72.0);
    final labelStyle = context.textStyles.labelMedium?.tabular.copyWith(
      fontWeight: FontWeight.w500,
    );
    return Semantics(
      container: true,
      label: stars == 1 ? '1 star: $count' : '$stars stars: $count',
      excludeSemantics: true,
      child: Row(
        children: [
          SizedBox(
            width: labelWidth,
            child: Row(
              children: [
                Text(
                  '$stars',
                  style: labelStyle?.copyWith(color: colorScheme.onSurface),
                ),
                const SizedBox(width: 2),
                AppIcon(
                  AppIcons.starFilled,
                  size: 12,
                  color: context.semanticColors.rating,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              backgroundColor: colorScheme.outlineVariant.withValues(
                alpha: 0.45,
              ),
              color: context.semanticColors.rating,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          SizedBox(
            width: countWidth,
            child: Text(
              '$count',
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.end,
              style: labelStyle?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
