import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';

enum RideHistoryFilter {
  all,
  completed,
  cancelled;

  String? get serverStatus => switch (this) {
    all => null,
    completed => 'completed',
    cancelled => 'cancelled',
  };
}

class RideHistorySummary extends StatelessWidget {
  const RideHistorySummary({
    required this.weeklyFare,
    required this.weeklyRideCount,
    super.key,
  });

  final double weeklyFare;
  final int weeklyRideCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _SummaryMetric(
                label: 'This week',
                value: formatPesoAmount(weeklyFare),
                valueKey: const ValueKey<String>('activity-weekly-fare'),
              ),
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              indent: AppSpacing.md,
              endIndent: AppSpacing.md,
              color: colors.outlineVariant,
            ),
            Expanded(
              child: _SummaryMetric(
                label: 'Rides taken',
                value: weeklyRideCount.toString(),
                valueKey: const ValueKey<String>('activity-weekly-ride-count'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RideHistoryFilters extends StatelessWidget {
  const RideHistoryFilters({
    required this.selectedFilter,
    required this.onSelected,
    super.key,
  });
  final RideHistoryFilter selectedFilter;
  final ValueChanged<RideHistoryFilter> onSelected;

  static const _tabs = RideHistoryFilter.values;

  double _indicatorAlignmentX(int index) {
    if (_tabs.length <= 1) return 0;
    return -1.0 + (2.0 * index / (_tabs.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final selectedIndex = _tabs.indexOf(selectedFilter);
    final duration = AppMotion.resolveDuration(context, AppMotion.medium);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
      ),
      child: Stack(
        children: [
          Row(
            children: [
              for (final filter in _tabs)
                Expanded(
                  child: _RideHistoryFilterTab(
                    filter: filter,
                    isSelected: filter == selectedFilter,
                    onTap: () => onSelected(filter),
                  ),
                ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: AnimatedAlign(
                duration: duration,
                curve: AppMotion.easeOut,
                alignment: Alignment(_indicatorAlignmentX(selectedIndex), 1),
                child: FractionallySizedBox(
                  widthFactor: 1 / _tabs.length,
                  child: Container(height: 2, color: colors.onSurface),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RideHistoryFilteredEmpty extends StatelessWidget {
  const RideHistoryFilteredEmpty({required this.filter, super.key});
  final RideHistoryFilter filter;

  @override
  Widget build(BuildContext context) {
    final (title, message) = switch (filter) {
      RideHistoryFilter.all => (
        'No rides yet',
        'Your completed and cancelled rides will appear here.',
      ),
      RideHistoryFilter.completed => (
        'No completed rides yet',
        'Rides you finish will appear here.',
      ),
      RideHistoryFilter.cancelled => (
        'No cancelled rides',
        'Rides you cancel will appear here.',
      ),
    };
    return AppEmptyView(
      illustration: AppIllustration.emptyList,
      title: title,
      message: message,
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.valueKey,
  });
  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            key: valueKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.titleLarge?.tabular.copyWith(
              color: colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _RideHistoryFilterTab extends StatelessWidget {
  const _RideHistoryFilterTab({
    required this.filter,
    required this.isSelected,
    required this.onTap,
  });
  final RideHistoryFilter filter;
  final bool isSelected;
  final VoidCallback onTap;

  String get _label => switch (filter) {
    RideHistoryFilter.all => 'All',
    RideHistoryFilter.completed => 'Completed',
    RideHistoryFilter.cancelled => 'Cancelled',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final duration = AppMotion.resolveDuration(context, AppMotion.medium);

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: ValueKey<String>('activity-filter-${filter.name}'),
          onTap: onTap,
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          overlayColor: AppQuietInteraction.focusOverlay(
            colors.primary,
            alpha: 0.08,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSize.minimumTouchTarget,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.sm,
                ),
                child: AnimatedDefaultTextStyle(
                  duration: duration,
                  curve: AppMotion.easeOut,
                  style:
                      (context.textStyles.labelLarge ??
                              DefaultTextStyle.of(context).style)
                          .copyWith(
                            color: isSelected
                                ? colors.onSurface
                                : colors.onSurfaceVariant,
                          ),
                  child: Text(
                    _label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
