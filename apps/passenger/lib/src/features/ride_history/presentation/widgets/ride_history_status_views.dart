import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/ride_history_header.dart';
import 'package:skeletonizer/skeletonizer.dart';

double _rideHistoryBottomClearance(BuildContext context) {
  return AppFloatingTabBar.height + MediaQuery.paddingOf(context).bottom + 10;
}

class RideHistoryMessageView extends StatelessWidget {
  const RideHistoryMessageView({
    super.key,
    required this.subtitle,
    required this.title,
    required this.message,
    this.headerTitle = 'Activity',
    this.showBackButton = false,
    this.showSubtitle = true,
    this.illustration,
    this.picture,
    this.actionLabel,
    this.onAction,
    this.isRefreshable = true,
  });

  final String subtitle;
  final String title;
  final String message;
  final String headerTitle;
  final bool showBackButton;
  final bool showSubtitle;
  final AppIllustration? illustration;
  final Widget? picture;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isRefreshable;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = MediaQuery.sizeOf(context).width < 360
        ? AppLayout.pagePadding
        : AppLayout.pagePaddingWide;

    return CustomScrollView(
      physics: isRefreshable
          ? const AlwaysScrollableScrollPhysics()
          : const ClampingScrollPhysics(),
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
              title: headerTitle,
              subtitle: showSubtitle ? subtitle : null,
              showBackButton: showBackButton,
            ),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyView(
            illustration: illustration,
            picture: picture,
            title: title,
            message: message,
            actionLabel: actionLabel,
            onAction: onAction,
            padding: EdgeInsets.fromLTRB(
              AppSpacing.xxxl,
              AppSpacing.xxl,
              AppSpacing.xxxl,
              _rideHistoryBottomClearance(context),
            ),
          ),
        ),
      ],
    );
  }
}

class RideHistoryLoadingView extends StatelessWidget {
  const RideHistoryLoadingView({
    super.key,
    required this.itemCount,
    this.title = 'Activity',
    this.subtitle = 'Your trips and receipts',
    this.showBackButton = false,
    this.showSubtitle = true,
    this.showSummary = true,
    this.showFilters = true,
  });

  final int itemCount;
  final String title;
  final String subtitle;
  final bool showBackButton;
  final bool showSubtitle;
  final bool showSummary;
  final bool showFilters;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = MediaQuery.sizeOf(context).width < 360
        ? AppLayout.pagePadding
        : AppLayout.pagePaddingWide;
    return CustomScrollView(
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
              title: title,
              subtitle: showSubtitle ? subtitle : null,
              showBackButton: showBackButton,
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          sliver: Skeletonizer.sliver(
            key: const ValueKey<String>('activity-loading-skeleton'),
            child: SliverList(
              delegate: SliverChildListDelegate([
                if (showSummary) ...[
                  const KeyedSubtree(
                    key: ValueKey<String>('activity-loading-summary'),
                    child: _ActivitySkeletonSummary(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (showFilters) ...[
                  const KeyedSubtree(
                    key: ValueKey<String>('activity-loading-filters'),
                    child: _ActivitySkeletonFilters(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                for (var index = 0; index < itemCount; index++) ...[
                  if (index == 0) ...[
                    const Bone.text(width: 92, fontSize: 12),
                    const SizedBox(height: AppSpacing.xs),
                  ] else
                    Divider(
                      height: 1,
                      indent: 60,
                      color: context.colorScheme.outlineVariant.withValues(
                        alpha: 0.7,
                      ),
                    ),
                  const ActivitySkeletonRideRow(),
                ],
              ]),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: _rideHistoryBottomClearance(context)),
        ),
      ],
    );
  }
}

class _ActivitySkeletonSummary extends StatelessWidget {
  const _ActivitySkeletonSummary();

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return AppHeroCard(
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          children: [
            const Expanded(child: _ActivitySkeletonMetric(valueWidth: 68)),
            VerticalDivider(
              width: 1,
              thickness: 1,
              indent: AppSpacing.md,
              endIndent: AppSpacing.md,
              color: colors.secondary,
            ),
            const Expanded(child: _ActivitySkeletonMetric(valueWidth: 30)),
          ],
        ),
      ),
    );
  }
}

class _ActivitySkeletonMetric extends StatelessWidget {
  const _ActivitySkeletonMetric({required this.valueWidth});

  final double valueWidth;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Bone.text(width: 68, fontSize: 12),
          const SizedBox(height: AppSpacing.xs),
          Bone.text(width: valueWidth, fontSize: 22),
        ],
      ),
    );
  }
}

class _ActivitySkeletonFilters extends StatelessWidget {
  const _ActivitySkeletonFilters();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
      ),
      child: const SizedBox(
        height: AppSize.minimumTouchTarget,
        child: Row(
          children: [
            Expanded(child: Center(child: Bone.text(width: 32, fontSize: 14))),
            Expanded(child: Center(child: Bone.text(width: 72, fontSize: 14))),
            Expanded(child: Center(child: Bone.text(width: 68, fontSize: 14))),
          ],
        ),
      ),
    );
  }
}

class ActivitySkeletonRideRows extends StatelessWidget {
  const ActivitySkeletonRideRows({this.itemCount = 3, super.key});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < itemCount; index++) ...[
          if (index == 0) ...[
            const Bone.text(width: 92, fontSize: 12),
            const SizedBox(height: AppSpacing.xs),
          ] else
            Divider(
              height: 1,
              indent: 60,
              color: context.colorScheme.outlineVariant.withValues(alpha: 0.7),
            ),
          const ActivitySkeletonRideRow(),
        ],
      ],
    );
  }
}

class ActivitySkeletonRideRow extends StatelessWidget {
  const ActivitySkeletonRideRow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Bone.circle(size: 40),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Bone.text(width: 146, fontSize: 15),
                SizedBox(height: 4),
                Bone.text(width: 104, fontSize: 13),
              ],
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          Bone.text(width: 48, fontSize: 14),
          SizedBox(width: AppSpacing.xs),
          Bone.icon(size: 16),
        ],
      ),
    );
  }
}
