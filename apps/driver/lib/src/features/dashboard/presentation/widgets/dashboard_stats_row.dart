import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class DashboardStatsRow extends StatelessWidget {
  const DashboardStatsRow({
    super.key,
    required this.isLoadingStats,
    required this.earnings,
    required this.completedTrips,
    this.hasExistingStats = false,
    this.hasError = false,
    this.errorMessage,
    this.onRetry,
  });

  final bool isLoadingStats;
  final double earnings;
  final int completedTrips;
  final bool hasExistingStats;
  final bool hasError;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoadingStats && !hasExistingStats) {
      return _buildInitialLoadingState(context);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppLayout.pagePadding,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 3,
                child: _DashboardStat(
                  label: 'Net earnings today',
                  value: hasError && !hasExistingStats
                      ? '—'
                      : formatPesoAmount(earnings),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                flex: 2,
                child: _DashboardStat(
                  label: 'Trips today',
                  value: hasError && !hasExistingStats
                      ? '—'
                      : '$completedTrips',
                ),
              ),
            ],
          ),
        ),
        if (hasError) _buildErrorState(context),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(
        left: AppLayout.pagePadding,
        right: AppLayout.pagePadding,
        top: AppSpacing.xs,
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: AppIcon(
              AppIcons.alertCircle,
              size: 15,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Expanded(
            child: Text(
              hasExistingStats
                  ? 'Showing last loaded stats.'
                  : (errorMessage ?? "Today's stats are unavailable."),
              style: context.textStyles.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          TextButton(
            key: const ValueKey<String>('driver-dashboard-stats-retry'),
            onPressed: onRetry,
            style:
                TextButton.styleFrom(
                  foregroundColor: colorScheme.onSurface,
                  enableFeedback: false,
                  splashFactory: NoSplash.splashFactory,
                ).copyWith(
                  overlayColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.focused)) {
                      return colorScheme.primary.withValues(alpha: 0.12);
                    }
                    return Colors.transparent;
                  }),
                ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialLoadingState(BuildContext context) {
    return const Skeletonizer.zone(
      key: ValueKey<String>('driver-dashboard-stats-loading'),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppLayout.pagePadding),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: _DashboardStatSkeleton(labelWidth: 112, valueWidth: 120),
            ),
            SizedBox(width: AppSpacing.lg),
            Expanded(
              flex: 2,
              child: _DashboardStatSkeleton(labelWidth: 64, valueWidth: 32),
            ),
          ],
        ),
      ),
    );
  }
}

class const _DashboardStat({required this.label, required this.value})
    extends StatelessWidget {
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.textStyles.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: context.textStyles.displaySmall?.tabular.copyWith(
              color: colors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class const _DashboardStatSkeleton({
  required this.labelWidth,
  required this.valueWidth,
}) extends StatelessWidget {
  final double labelWidth;
  final double valueWidth;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Bone.text(width: labelWidth, fontSize: 14),
        const SizedBox(height: AppSpacing.xs),
        Bone.text(width: valueWidth, fontSize: 28),
      ],
    );
  }
}
