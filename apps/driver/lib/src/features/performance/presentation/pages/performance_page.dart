import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/performance/domain/entities/performance_stats.dart';
import 'package:driver/src/features/performance/presentation/bloc/performance_cubit.dart';
import 'package:driver/src/features/performance/presentation/bloc/performance_state.dart';
import 'package:driver/src/features/performance/presentation/bloc/ride_ratings_cubit.dart';
import 'package:driver/src/features/performance/presentation/widgets/performance_sections.dart';
import 'package:driver/src/features/performance/presentation/widgets/ride_ratings_section.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const PerformancePage({super.key, this.onBack, this.onRefresh})
    extends StatelessWidget {
  static const _loadingStats = PerformanceStats(
    todayEarningsAmount: 24500,
    todayCompletedTrips: 4,
    totalTrips: 48,
    completedTrips: 44,
    totalEarningsAmount: 1850000,
    averageRating: 4.9,
    ratingDistribution: [0, 0, 1, 4, 30],
    standing: DriverStanding(
      settledTrips: 48,
      driverFaultCancellations: 1,
      passengerFaultCancellations: 2,
      completionRatePercent: 92,
    ),
  );

  final VoidCallback? onBack;
  final Future<void> Function()? onRefresh;

  Future<void> _load(BuildContext context) => Future.wait([
    BlocProvider.of<PerformanceCubit>(context).load(),
    BlocProvider.of<RideRatingsCubit>(context).load(),
  ]);

  @override
  Widget build(BuildContext context) {
    return AppSecondaryPage(
      title: 'Performance',
      onBack: onBack ?? () => context.pop(),
      maxWidth: AppLayout.pageMaxWidth,
      child: BlocBuilder<PerformanceCubit, PerformanceState>(
        builder: (context, state) => RefreshIndicator(
          color: context.colorScheme.onSurface,
          onRefresh: onRefresh ?? () => _load(context),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth < 360
                  ? AppLayout.pagePadding
                  : AppLayout.pagePaddingWide;
              final stats = state.stats;

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  AppSpacing.lg,
                  horizontalPadding,
                  AppSpacing.xxxl,
                ),
                children: [
                  if (stats != null)
                    AnimatedSize(
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.fast,
                      ),
                      curve: AppMotion.easeOut,
                      alignment: Alignment.topCenter,
                      child: state.errorMessage != null
                          ? Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.lg,
                              ),
                              child: AppErrorBanner(
                                message: state.errorMessage!,
                                onRetry: () => unawaited(_load(context)),
                                onDismiss: () =>
                                    BlocProvider.of<PerformanceCubit>(context)
                                        .dismissError(),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  if (stats != null) ...[
                    ..._buildStatsSections(stats),
                    const RideRatingsSection(),
                  ] else if (state.isLoading)
                    ExcludeSemantics(
                      child: Skeletonizer(
                        key: const ValueKey<String>(
                          'driver-performance-loading-skeleton',
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _buildStatsSections(_loadingStats),
                        ),
                      ),
                    )
                  else if (state.errorMessage case final errorMessage?)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xxxl,
                      ),
                      child: AppRetryErrorView(
                        illustration: AppIllustration.offline,
                        title: 'Unable to load performance',
                        message: errorMessage,
                        onRetry: () => unawaited(_load(context)),
                      ),
                    )
                  else
                    const AppEmptyView(
                      illustration: AppIllustration.ratings,
                      title: 'No performance to show yet',
                      message: 'Finish trips to see your rating and completion here.',
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStatsSections(PerformanceStats stats) {
    final hasRatings = stats.ratingDistribution.any((count) => count > 0);
    return [
      PerformanceRatingSummary(stats: stats),
      const SizedBox(height: AppSpacing.xxl),
      PerformanceTripStats(stats: stats),
      if (hasRatings) ...[
        const SizedBox(height: AppSpacing.xxl),
        PerformanceRatingBreakdown(stats: stats),
      ],
    ];
  }
}
