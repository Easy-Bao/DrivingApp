import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';
import 'package:passenger/src/features/ride_history/presentation/formatters/ride_history_presenter.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/ride_card.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/ride_history_controls.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/ride_history_header.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

class RideHistoryListView extends StatefulWidget {
  const RideHistoryListView({
    required this.activeRides,
    required this.pastRides,
    required this.referenceTime,
    required this.onRideTap,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.loadMoreError,
    this.onLoadMore,
    this.weeklyFare,
    this.weeklyRideCount,
    this.headerTitle = 'Activity',
    this.headerSubtitle = 'Your trips and receipts',
    this.showBackButton = false,
    this.showHeaderSubtitle = true,
    this.showSummary = true,
    this.showFilters = true,
    this.filter = RideHistoryFilter.all,
    this.query = '',
    this.isFiltering = false,
    this.onFilterChanged,
    this.onQueryChanged,
    super.key,
  });

  final List<RideHistory> activeRides;
  final List<RideHistory> pastRides;
  final DateTime referenceTime;
  final ValueChanged<RideHistory> onRideTap;
  final bool hasMore;
  final bool isLoadingMore;
  final String? loadMoreError;
  final VoidCallback? onLoadMore;
  final double? weeklyFare;
  final int? weeklyRideCount;
  final String headerTitle;
  final String headerSubtitle;
  final bool showBackButton;
  final bool showHeaderSubtitle;
  final bool showSummary;
  final bool showFilters;

  /// The filter the past rides were loaded for.
  final RideHistoryFilter filter;

  /// The search text the past rides were loaded for.
  final String query;

  /// Whether rides for a new filter or search are loading.
  final bool isFiltering;
  final ValueChanged<RideHistoryFilter>? onFilterChanged;
  final ValueChanged<String>? onQueryChanged;

  @override
  State<RideHistoryListView> createState() => _RideHistoryListViewState();
}

class _RideHistoryListViewState extends State<RideHistoryListView> {
  static const _searchDelay = Duration(milliseconds: 350);

  /// How close to the end of the list, in pixels, the next page starts
  /// loading.
  static const _loadMoreThreshold = 200.0;

  late final TextEditingController _searchController = TextEditingController(
    text: widget.query,
  );
  Timer? _searchTimer;

  RideHistoryFilter get _selectedFilter => widget.filter;

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String text) {
    _searchTimer?.cancel();
    _searchTimer = Timer(_searchDelay, () {
      if (mounted) widget.onQueryChanged?.call(text.trim());
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis == Axis.vertical &&
        notification.metrics.extentAfter < _loadMoreThreshold &&
        widget.hasMore &&
        !widget.isLoadingMore &&
        !widget.isFiltering &&
        widget.loadMoreError == null) {
      widget.onLoadMore?.call();
    }
    return false;
  }

  List<RideHistory>? _cachedPastRides;
  DateTime? _cachedReferenceTime;
  bool? _cachedAlwaysUse24HourFormat;
  RideHistoryFilter? _cachedFilter;

  late RideHistoryPresenter _presenter;
  List<RideHistory> _filteredRides = const [];
  Map<String, List<RideHistory>> _groupedRides = const {};
  double _fallbackWeeklyFare = 0;
  int _fallbackWeeklyRideCount = 0;

  void _syncMemoizedRides({required bool alwaysUse24HourFormat}) {
    final ridesUnchanged =
        identical(_cachedPastRides, widget.pastRides) ||
        listEquals(_cachedPastRides, widget.pastRides);
    if (ridesUnchanged &&
        _cachedReferenceTime == widget.referenceTime &&
        _cachedAlwaysUse24HourFormat == alwaysUse24HourFormat &&
        _cachedFilter == _selectedFilter) {
      return;
    }

    _cachedPastRides = widget.pastRides;
    _cachedReferenceTime = widget.referenceTime;
    _cachedAlwaysUse24HourFormat = alwaysUse24HourFormat;
    _cachedFilter = _selectedFilter;

    _presenter = RideHistoryPresenter(
      widget.referenceTime,
      alwaysUse24HourFormat: alwaysUse24HourFormat,
    );
    final sortedPastRides = _presenter.sortPastRides(widget.pastRides);
    _filteredRides = _filterRides(sortedPastRides);
    _groupedRides = _presenter.groupRides(_filteredRides);
    final fallbackWeeklyRides = _presenter.completedRidesThisWeek(
      sortedPastRides,
    );
    _fallbackWeeklyRideCount = fallbackWeeklyRides.length;
    _fallbackWeeklyFare = fallbackWeeklyRides.fold<double>(
      0,
      (total, ride) => total + _presenter.priceValue(ride.price),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = MediaQuery.sizeOf(context).width < 360
        ? AppLayout.pagePadding
        : AppLayout.pagePaddingWide;
    _syncMemoizedRides(
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

    final showLoadMore =
        !widget.isFiltering &&
        (widget.hasMore ||
            (widget.loadMoreError != null &&
                !AppNetworkStatusScope.isUnavailableOf(context)));

    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: CustomScrollView(
        key: const ValueKey<String>('passenger-activity-history'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              AppSpacing.sm,
              horizontalPadding,
              AppSpacing.xl,
            ),
            sliver: SliverToBoxAdapter(
              child: RideHistoryHeader(
                title: widget.headerTitle,
                subtitle: widget.showHeaderSubtitle
                    ? widget.headerSubtitle
                    : null,
                showBackButton: widget.showBackButton,
              ),
            ),
          ),
          if (widget.activeRides.isNotEmpty)
            ..._activeRideSlivers(_presenter, horizontalPadding),
          if (widget.showSummary)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              sliver: SliverToBoxAdapter(
                child: RideHistorySummary(
                  weeklyFare: widget.weeklyFare ?? _fallbackWeeklyFare,
                  weeklyRideCount:
                      widget.weeklyRideCount ?? _fallbackWeeklyRideCount,
                ),
              ),
            ),
          if (widget.showFilters)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                AppSpacing.md,
                horizontalPadding,
                AppSpacing.lg,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RideHistoryFilters(
                      selectedFilter: _selectedFilter,
                      onSelected: _selectFilter,
                    ),
                    if (widget.onQueryChanged != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      RideHistorySearchField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        onCleared: () {
                          _searchTimer?.cancel();
                          widget.onQueryChanged?.call('');
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (widget.isFiltering)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: AppSpacing.xl),
                child: Center(
                  child: SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            )
          else if (_filteredRides.isEmpty && !showLoadMore)
            if (widget.activeRides.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 64),
                  child: RideHistoryFilteredEmpty(
                    filter: _selectedFilter,
                    query: widget.query,
                  ),
                ),
              )
            else
              SliverFillRemaining(
                hasScrollBody: false,
                child: RideHistoryFilteredEmpty(
                  filter: _selectedFilter,
                  query: widget.query,
                ),
              )
          else
            ..._historySlivers(_groupedRides, _presenter, horizontalPadding),
          // An empty page that still has more to load keeps the footer, so
          // older rides stay reachable.
          if (showLoadMore)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                AppSpacing.md,
                horizontalPadding,
                0,
              ),
              sliver: SliverToBoxAdapter(child: _buildLoadMore()),
            ),
          if (_filteredRides.isNotEmpty || showLoadMore)
            const SliverToBoxAdapter(child: SizedBox(height: 112)),
        ],
      ),
    );
  }

  Widget _buildLoadMore() {
    final colors = context.colorScheme;
    if (widget.isLoadingMore) {
      return Center(
        child: SizedBox.square(
          dimension: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: colors.onSurface,
          ),
        ),
      );
    }
    final isOffline = AppNetworkStatusScope.isUnavailableOf(context);
    final loadMoreError = isOffline ? null : widget.loadMoreError;
    return Column(
      children: [
        if (loadMoreError != null) ...[
          Text(
            loadMoreError,
            textAlign: TextAlign.center,
            style: context.textStyles.bodySmall?.copyWith(
              color: colors.error,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
        ],
        TextButton.icon(
          onPressed: widget.onLoadMore,
          style:
              TextButton.styleFrom(
                foregroundColor: colors.onSurface,
                enableFeedback: false,
                splashFactory: NoSplash.splashFactory,
                minimumSize: const Size(0, AppSize.minimumTouchTarget),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ).copyWith(
                overlayColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.focused)
                      ? colors.primary.withValues(alpha: 0.12)
                      : Colors.transparent,
                ),
              ),
          icon: const Icon(LucideIcons.chevron_down, size: 16),
          label: Text(loadMoreError == null ? 'Load more rides' : 'Retry'),
        ),
      ],
    );
  }

  void _selectFilter(RideHistoryFilter filter) {
    if (filter == _selectedFilter) return;
    widget.onFilterChanged?.call(filter);
  }

  List<RideHistory> _filterRides(List<RideHistory> rides) {
    return switch (_selectedFilter) {
      RideHistoryFilter.all => rides,
      RideHistoryFilter.completed =>
        rides
            .where(
              (ride) =>
                  RideStatus.fromString(ride.status) == RideStatus.completed,
            )
            .toList(),
      RideHistoryFilter.cancelled =>
        rides
            .where(
              (ride) =>
                  RideStatus.fromString(ride.status) == RideStatus.cancelled,
            )
            .toList(),
    };
  }

  List<Widget> _activeRideSlivers(
    RideHistoryPresenter presenter,
    double horizontalPadding,
  ) {
    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          0,
          horizontalPadding,
          AppSpacing.sm,
        ),
        sliver: const SliverToBoxAdapter(
          child: RideHistorySectionLabel(label: 'Active ride'),
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        sliver: SliverList.builder(
          itemCount: widget.activeRides.length,
          itemBuilder: (context, index) {
            final ride = widget.activeRides[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ActiveRideCard(
                ride: ride,
                presenter: presenter,
                onTap: () => widget.onRideTap(ride),
              ),
            );
          },
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
    ];
  }

  List<Widget> _historySlivers(
    Map<String, List<RideHistory>> groupedRides,
    RideHistoryPresenter presenter,
    double horizontalPadding,
  ) {
    final slivers = <Widget>[];
    final entries = groupedRides.entries.toList();
    for (var groupIndex = 0; groupIndex < entries.length; groupIndex++) {
      final entry = entries[groupIndex];
      slivers
        ..add(
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              groupIndex == 0 ? 0 : AppSpacing.lg,
              horizontalPadding,
              AppSpacing.xs,
            ),
            sliver: SliverToBoxAdapter(
              child: RideHistorySectionLabel(label: entry.key),
            ),
          ),
        )
        ..add(
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            sliver: SliverList.builder(
              itemCount: entry.value.length,
              itemBuilder: (context, index) {
                final ride = entry.value[index];
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (index > 0)
                      Divider(
                        height: 1,
                        indent: 54,
                        color: context.colorScheme.outlineVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    PastRideCard(
                      ride: ride,
                      presenter: presenter,
                      onTap: () => widget.onRideTap(ride),
                    ),
                  ],
                );
              },
            ),
          ),
        );
    }
    return slivers;
  }
}
