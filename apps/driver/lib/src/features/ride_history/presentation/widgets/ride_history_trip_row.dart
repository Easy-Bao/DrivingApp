import 'package:design_system/design_system.dart';
import 'package:driver/src/core/formatters/value_formatters.dart';
import 'package:driver/src/features/ride_history/presentation/bloc/ride_history_state.dart';
import 'package:driver/src/features/ride_history/presentation/formatters/trip_history_grouper.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const TripHistoryRow({super.key, required this.trip, required this.onTap})
    extends StatelessWidget {
  final Map<String, dynamic> trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final status = (valueAsString(trip['status']) ?? 'completed').toLowerCase();
    final isCompleted = status == 'completed';
    final isCanceled = status == 'cancelled' || status == 'canceled';
    final statusLabel = isCompleted
        ? 'Completed'
        : isCanceled
        ? 'Cancelled'
        : sentenceCase(status.replaceAll('_', ' '), 'Trip');
    final fromName = valueAsString(trip['pickup_name']) ?? 'Pickup';
    final toName = valueAsString(trip['dropoff_name']) ?? 'Drop-off';
    final formattedFareAmount = fareInPesos(trip);
    final fareText = formattedFareAmount == null
        ? '—'
        : formatPesoAmount(formattedFareAmount);
    final tripTime = formatDriverTripClockTime(
      trip,
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final rawDistance = trip['distance_km'];
    final distance =
        rawDistance is num && rawDistance.isFinite && rawDistance > 0
        ? DistanceFormatter.fromKilometers(rawDistance)
        : null;

    return Semantics(
      button: true,
      child: AppPressable(
        child: InkWell(
          key: ValueKey<String>(
            'driver-trip-row-${valueAsString(trip['id']) ?? tripTime}',
          ),
          borderRadius: BorderRadius.circular(AppRadius.md),
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          overlayColor: AppQuietInteraction.focusOverlay(colorScheme.primary),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$statusLabel · $tripTime',
                        style: textStyles.bodySmall?.tabular.copyWith(
                          color: isCanceled
                              ? colorScheme.error
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      fareText,
                      style: textStyles.bodyLarge?.tabular.copyWith(
                        fontWeight: AppFontWeight.strong,
                        color: isCanceled
                            ? colorScheme.onSurfaceVariant
                            : colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                CompactRouteTimeline(pickup: fromName, dropoff: toName),
                if (distance != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    distance,
                    style: textStyles.bodySmall?.tabular.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const TripHistoryLoadingSkeleton({
  super.key,
  required this.horizontalPadding,
}) extends StatelessWidget {
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return Skeletonizer.zone(
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          AppSpacing.md,
          horizontalPadding,
          AppSpacing.xxxl,
        ),
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        itemCount: 4,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, _) => const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Bone.text(width: 132, fontSize: 12),
                  Bone.text(width: 64, fontSize: 16),
                ],
              ),
              SizedBox(height: AppSpacing.md),
              Bone.text(width: 190, fontSize: 14),
              SizedBox(height: AppSpacing.sm),
              Bone.text(width: 150, fontSize: 14),
              SizedBox(height: AppSpacing.md),
              Bone.text(width: 56, fontSize: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class const TripHistoryMessageState({
  super.key,
  required this.horizontalPadding,
  required this.title,
  required this.message,
  required this.illustration,
  required this.onRefresh,
  this.actionLabel,
  this.onAction,
}) extends StatelessWidget {
  final double horizontalPadding;
  final String title;
  final String message;
  final AppIllustration illustration;
  final RefreshCallback onRefresh;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: context.colorScheme.onSurface,
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: AppEmptyView(
              illustration: illustration,
              title: title,
              message: message,
              actionLabel: actionLabel,
              onAction: onAction,
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: AppSpacing.xxxl,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const TripHistoryLoadMoreFooter({
  super.key,
  required this.state,
  required this.onLoadMore,
}) extends StatelessWidget {
  final TripHistoryState state;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    if (state.isLoadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      );
    }
    final isOffline = AppNetworkStatusScope.isUnavailableOf(context);
    final loadMoreError = isOffline ? null : state.loadMoreError;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.md),
      child: Column(
        children: [
          if (loadMoreError != null) ...[
            Text(
              loadMoreError,
              textAlign: TextAlign.center,
              style: context.textStyles.bodySmall?.copyWith(
                color: colorScheme.error,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          TextButton.icon(
            onPressed: onLoadMore,
            style: AppQuietInteraction.textButtonStyle(colorScheme),
            icon: const AppIcon(AppIcons.chevronDown, size: 16),
            label: Text(loadMoreError == null ? 'Load more trips' : 'Retry'),
          ),
        ],
      ),
    );
  }
}
