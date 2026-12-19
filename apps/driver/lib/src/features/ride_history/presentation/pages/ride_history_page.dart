import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/ride_history/presentation/bloc/ride_history_cubit.dart';
import 'package:driver/src/features/ride_history/presentation/bloc/ride_history_state.dart';
import 'package:driver/src/features/ride_history/presentation/formatters/trip_history_grouper.dart';
import 'package:driver/src/features/ride_history/presentation/widgets/ride_history_filter_bar.dart';
import 'package:driver/src/features/ride_history/presentation/widgets/ride_history_trip_row.dart';
import 'package:driver/src/features/ride_history/ride_history_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class const TripHistoryPage({super.key, this.tabNavigation, this.tabIndex = 1})
    extends StatefulWidget {
  final TabNavigationCoordinator? tabNavigation;
  final int tabIndex;

  @override
  State<TripHistoryPage> createState() => _TripHistoryPageState();
}

class _TripHistoryPageState extends State<TripHistoryPage>
    with SingleTickerProviderStateMixin {
  static const Duration _transitionDuration = AppMotion.medium;
  static const double _loadMoreThreshold = 200;

  late final AnimationController _filterTransitionController;
  late final CurvedAnimation _filterTransitionCurve;
  double _slideDirection = 0;
  bool _pendingFilterEntrance = false;

  List<Map<String, dynamic>>? _cachedTrips;
  DriverTripHistoryFilter? _cachedFilter;
  DriverTripHistoryGroups? _cachedGroups;

  bool _isTabSelected = false;

  @override
  void initState() {
    super.initState();
    final tabNavigation = widget.tabNavigation;
    if (tabNavigation != null) {
      _isTabSelected = tabNavigation.selectedIndex == widget.tabIndex;
      tabNavigation.addListener(_onTabChanged);
    }
    _filterTransitionController = AnimationController(
      vsync: this,
      duration: _transitionDuration,
      value: 1,
    );
    _filterTransitionCurve = CurvedAnimation(
      parent: _filterTransitionController,
      curve: AppMotion.easeOut,
    );
  }

  @override
  void dispose() {
    widget.tabNavigation?.removeListener(_onTabChanged);
    _filterTransitionCurve.dispose();
    _filterTransitionController.dispose();
    super.dispose();
  }

  TripHistoryCubit get _cubit => BlocProvider.of<TripHistoryCubit>(context);

  void _onTabChanged() {
    final tabNavigation = widget.tabNavigation;
    if (!mounted || tabNavigation == null) return;
    final wasSelected = _isTabSelected;
    _isTabSelected = tabNavigation.selectedIndex == widget.tabIndex;
    if (_isTabSelected && !wasSelected) unawaited(_cubit.load());
  }

  void _selectFilter(DriverTripHistoryFilter next) {
    final current = _cubit.state.filter;
    if (next == current) return;
    setState(() {
      _slideDirection = next.index > current.index ? 1.0 : -1.0;
      _pendingFilterEntrance = true;
    });
    unawaited(_cubit.setFilter(next));
  }

  void _triggerFilterEntrance() {
    if (!_pendingFilterEntrance) return;
    _pendingFilterEntrance = false;
    if (AppMotion.reduceMotion(context)) {
      _filterTransitionController.value = 1;
      return;
    }
    final start = _filterTransitionController.isAnimating ? 0.35 : 0.0;
    unawaited(_filterTransitionController.forward(from: start));
  }

  void _clearFilters() => _selectFilter(DriverTripHistoryFilter.all);

  void _openTrip(Map<String, dynamic> trip) {
    final id = trip['id']?.toString().trim() ?? '';
    if (id.isEmpty) return;
    unawaited(
      TripDetailRoute(
        rideId: id,
        $extra: TripDetailRouteExtra(trip: trip),
      ).push<void>(context),
    );
  }

  bool _onScroll(ScrollNotification notification, TripHistoryState state) {
    if (notification.metrics.axis == Axis.vertical &&
        notification.metrics.extentAfter < _loadMoreThreshold &&
        state.hasMore &&
        !state.isLoadingMore &&
        state.loadMoreError == null) {
      unawaited(_cubit.loadMore());
    }
    return false;
  }

  DriverTripHistoryGroups _groupsFor(TripHistoryState state) {
    final trips = state.trips;
    final cached = _cachedGroups;
    if (cached != null &&
        identical(trips, _cachedTrips) &&
        _cachedFilter == state.filter) {
      return cached;
    }
    final computed = groupDriverTrips(trips, state.filter);
    _cachedTrips = trips;
    _cachedFilter = state.filter;
    _cachedGroups = computed;
    return computed;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppLayout.pageMaxWidth),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding = constraints.maxWidth < 360
                    ? AppLayout.pagePadding
                    : AppLayout.pagePaddingWide;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        AppSpacing.sm,
                        horizontalPadding,
                        AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const AppPageHeader(title: 'Trip History'),
                          const SizedBox(height: AppSpacing.lg),
                          BlocSelector<
                            TripHistoryCubit,
                            TripHistoryState,
                            DriverTripHistoryFilter
                          >(
                            selector: (state) => state.filter,
                            builder: (context, filter) => TripHistoryFilterBar(
                              selectedFilter: filter,
                              onSelected: _selectFilter,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: context.colorScheme.outlineVariant.withValues(
                        alpha: 0.7,
                      ),
                    ),
                    Expanded(
                      child: BlocConsumer<TripHistoryCubit, TripHistoryState>(
                        listenWhen: (previous, current) =>
                            _pendingFilterEntrance &&
                            (!current.isLoading || current.trips.isNotEmpty),
                        listener: (_, _) => _triggerFilterEntrance(),
                        builder: (context, state) => _buildBody(
                          context,
                          state,
                          horizontalPadding: horizontalPadding,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    TripHistoryState state, {
    required double horizontalPadding,
  }) {
    final hasTrips = state.trips.isNotEmpty;
    final isNetworkUnavailable = AppNetworkStatusScope.isUnavailableOf(context);
    final errorMessage = state.errorMessage;
    if (state.isLoading && !hasTrips) {
      return TripHistoryLoadingSkeleton(horizontalPadding: horizontalPadding);
    }
    if (errorMessage != null && !hasTrips && isNetworkUnavailable) {
      return TripHistoryMessageState(
        horizontalPadding: horizontalPadding,
        title: 'You are offline',
        message: 'Your trips will load when you are back online.',
        icon: AppIcons.wifiOff,
        actionLabel: 'Try again',
        onAction: () => BlocProvider.of<TripHistoryCubit>(context).load(),
        onRefresh: () => BlocProvider.of<TripHistoryCubit>(context).load(),
      );
    }
    if (errorMessage != null && !hasTrips && !isNetworkUnavailable) {
      return TripHistoryMessageState(
        horizontalPadding: horizontalPadding,
        title: 'Couldn’t load trips',
        message: errorMessage,
        icon: AppIcons.alertCircle,
        actionLabel: 'Try again',
        onAction: () => BlocProvider.of<TripHistoryCubit>(context).load(),
        onRefresh: () => BlocProvider.of<TripHistoryCubit>(context).load(),
      );
    }

    final grouped = _groupsFor(state);
    final hasRefreshError =
        errorMessage != null && hasTrips && !isNetworkUnavailable;
    final hasLoadMoreItem =
        state.hasMore ||
        state.isLoadingMore ||
        (state.loadMoreError != null && !isNetworkUnavailable);
    // One list item per date header and per trip, so a busy day builds only
    // the rows on screen.
    final rows = <_TripHistoryListRow>[
      for (final entry in grouped.entries) ...[
        _TripHistoryListRow.header(entry.key),
        for (var index = 0; index < entry.value.length; index++)
          _TripHistoryListRow.trip(
            entry.value[index],
            isLastInDay: index == entry.value.length - 1,
          ),
      ],
    ];

    final reduceMotion = AppMotion.reduceMotion(context);
    return FadeTransition(
      opacity: _filterTransitionCurve,
      child: AnimatedBuilder(
        animation: _filterTransitionCurve,
        builder: (context, child) {
          if (reduceMotion) return child!;
          final progress = _filterTransitionCurve.value;
          final dx = _slideDirection * 10 * (1 - progress);
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: grouped.filteredTrips.isEmpty && !hasLoadMoreItem
            ? _buildEmptyState(
                context,
                filter: state.filter,
                horizontalPadding: horizontalPadding,
              )
            : RefreshIndicator(
                color: context.colorScheme.onSurface,
                onRefresh: () =>
                    BlocProvider.of<TripHistoryCubit>(context).load(),
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) =>
                      _onScroll(notification, state),
                  child: ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      AppSpacing.sm,
                      horizontalPadding,
                      AppSpacing.xxxl,
                    ),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: ClampingScrollPhysics(),
                    ),
                    itemCount:
                        rows.length +
                        (hasRefreshError ? 1 : 0) +
                        (hasLoadMoreItem ? 1 : 0),
                    itemBuilder: (context, groupIndex) {
                      if (hasRefreshError && groupIndex == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.md,
                            bottom: AppSpacing.xs,
                          ),
                          child: AppErrorBanner(
                            message: errorMessage,
                            onRetry: () =>
                                BlocProvider.of<TripHistoryCubit>(context)
                                    .load(),
                            onDismiss: () =>
                                BlocProvider.of<TripHistoryCubit>(context)
                                    .dismissError(),
                          ),
                        );
                      }
                      final contentIndex =
                          groupIndex - (hasRefreshError ? 1 : 0);
                      if (hasLoadMoreItem && contentIndex == rows.length) {
                        return TripHistoryLoadMoreFooter(
                          state: state,
                          onLoadMore: () =>
                              BlocProvider.of<TripHistoryCubit>(context)
                                  .loadMore(),
                        );
                      }
                      final row = rows[contentIndex];
                      final trip = row.trip;
                      if (trip == null) {
                        return Padding(
                          padding: EdgeInsets.only(
                            top: contentIndex == 0
                                ? AppSpacing.md
                                : AppSpacing.xl,
                            bottom: AppSpacing.sm,
                          ),
                          child: Semantics(
                            header: true,
                            child: Text(
                              row.dateLabel.toUpperCase(),
                              style: context.textStyles.labelSmall?.copyWith(
                                fontWeight: FontWeight.w500,
                                color: context.colorScheme.onSurfaceVariant,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                        );
                      }
                      final tripRow = TripHistoryRow(
                        trip: trip,
                        onTap: () => _openTrip(trip),
                      );
                      if (row.isLastInDay) return tripRow;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          tripRow,
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: context.colorScheme.outlineVariant
                                .withValues(alpha: 0.7),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required DriverTripHistoryFilter filter,
    required double horizontalPadding,
  }) {
    final (title, message, icon) = switch (filter) {
      DriverTripHistoryFilter.all => (
        'No trips yet',
        'Completed and canceled trips will appear here.',
        AppIcons.activity,
      ),
      DriverTripHistoryFilter.completed => (
        'No completed trips yet',
        'Completed trips will appear here.',
        AppIcons.checkCircle,
      ),
      DriverTripHistoryFilter.cancelled => (
        'No canceled trips',
        'Canceled trips will appear here.',
        AppIcons.closeCircle,
      ),
    };
    final isFiltered = filter != DriverTripHistoryFilter.all;
    return TripHistoryMessageState(
      horizontalPadding: horizontalPadding,
      title: title,
      message: message,
      icon: icon,
      actionLabel: isFiltered ? 'Show all trips' : null,
      onAction: isFiltered ? _clearFilters : null,
      onRefresh: () => BlocProvider.of<TripHistoryCubit>(context).load(),
    );
  }
}

final class _TripHistoryListRow {
  const _TripHistoryListRow.header(this.dateLabel)
    : trip = null,
      isLastInDay = false;

  const _TripHistoryListRow.trip(this.trip, {required this.isLastInDay})
    : dateLabel = '';

  final String dateLabel;
  final Map<String, dynamic>? trip;
  final bool isLastInDay;
}
