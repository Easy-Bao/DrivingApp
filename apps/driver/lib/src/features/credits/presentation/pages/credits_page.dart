import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/credits_routes.dart';
import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/presentation/bloc/credits_cubit.dart';
import 'package:driver/src/features/credits/presentation/bloc/credits_state.dart';
import 'package:driver/src/features/credits/presentation/widgets/credit_sections.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const CreditsPage({super.key, this.onBack, this.onTopUp})
    extends StatelessWidget {
  static const _loadingSummary = CreditSummary(
    balance: 100,
    bookingFee: 5,
    canTakeBookings: true,
  );
  static const _loadMoreExtent = 320.0;

  final VoidCallback? onBack;
  final Future<bool?> Function()? onTopUp;

  Future<void> _openTopUp(BuildContext context, CreditsCubit cubit) async {
    final submitted =
        await (onTopUp?.call() ??
            const DriverCreditTopUpRoute().push<bool>(context));
    if (submitted == true && !cubit.isClosed) await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    return AppSecondaryPage(
      title: 'Credits',
      onBack: onBack ?? () => context.pop(),
      maxWidth: AppLayout.pageMaxWidth,
      child: BlocBuilder<CreditsCubit, CreditsState>(
        builder: (context, state) {
          final cubit = BlocProvider.of<CreditsCubit>(context);
          return RefreshIndicator(
            color: context.colorScheme.onSurface,
            onRefresh: cubit.load,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.extentAfter < _loadMoreExtent &&
                    state.hasMore &&
                    !state.isLoading &&
                    !state.isLoadingMore &&
                    state.loadMoreErrorMessage == null) {
                  unawaited(cubit.loadMore());
                }
                return false;
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final horizontalPadding = constraints.maxWidth < 360
                      ? AppLayout.pagePadding
                      : AppLayout.pagePaddingWide;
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
                    children: _buildChildren(context, state, cubit),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildChildren(
    BuildContext context,
    CreditsState state,
    CreditsCubit cubit,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textStyles = context.textStyles;
    final summary = state.summary;
    if (summary == null) {
      if (state.errorMessage case final errorMessage?) {
        return [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxxl),
            child: AppRetryErrorView(
              title: 'Unable to load credits',
              message: errorMessage,
              onRetry: () => unawaited(cubit.load()),
            ),
          ),
        ];
      }
      return const [
        ExcludeSemantics(
          child: Skeletonizer(
            key: ValueKey<String>('driver-credits-loading-skeleton'),
            child: CreditBalanceSummary(summary: _loadingSummary),
          ),
        ),
      ];
    }

    final pendingCount = state.topUps
        .where((topUp) => topUp.status == CreditTopUpStatus.pending)
        .length;
    final hasPendingLimit = pendingCount >= CreditTopUp.maxPendingCount;

    return [
      if (state.errorMessage case final errorMessage?)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: AppErrorBanner(
            message: errorMessage,
            onRetry: () => unawaited(cubit.load()),
            onDismiss: cubit.dismissError,
          ),
        ),
      CreditBalanceSummary(summary: summary),
      const SizedBox(height: AppSpacing.md),
      FilledButton(
        key: const ValueKey<String>('driver-credits-top-up'),
        onPressed: hasPendingLimit
            ? null
            : () => unawaited(_openTopUp(context, cubit)),
        style: AppQuietInteraction.filledButtonStyle(context),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              AppIcons.plus,
              size: 16,
              color: hasPendingLimit
                  ? colorScheme.onSurfaceVariant.withValues(alpha: 0.45)
                  : colorScheme.onPrimary,
            ),
            const SizedBox(width: AppSpacing.sm),
            const Text('Top up'),
          ],
        ),
      ),
      if (hasPendingLimit) ...[
        const SizedBox(height: AppSpacing.sm),
        Container(
          key: const ValueKey<String>('driver-credits-pending-limit'),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: semantic.warningContainer,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: semantic.warning.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: AppIcon(
                  AppIcons.clock,
                  size: 16,
                  color: semantic.onWarningContainer,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'You have ${CreditTopUp.maxPendingCount} top ups under review. '
                  'Wait for one to be reviewed before sending another.',
                  style: textStyles.bodySmall?.copyWith(
                    color: semantic.onWarningContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      if (state.topUps.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xxl),
        CreditSectionTitle(
          'Top ups',
          trailing: pendingCount > 0 ? '$pendingCount under review' : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppSurfaceCard(
          color: colorScheme.surfaceContainerLowest,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, topUp) in state.topUps.indexed) ...[
                if (index > 0)
                  Divider(
                    height: 1,
                    indent: AppSpacing.lg,
                    endIndent: AppSpacing.lg,
                    color: colorScheme.outlineVariant,
                  ),
                CreditTopUpTile(
                  key: ValueKey<String>(topUp.reference),
                  topUp: topUp,
                ),
              ],
            ],
          ),
        ),
      ],
      const SizedBox(height: AppSpacing.xxl),
      const CreditSectionTitle('History'),
      const SizedBox(height: AppSpacing.sm),
      if (state.entries.isEmpty)
        AppSurfaceCard(
          color: colorScheme.surfaceContainerLowest,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl,
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: AppIcon(
                  AppIcons.receipt,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'No credit activity yet.',
                style: textStyles.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Booking fees, approved top ups, and refunds will appear here.',
                textAlign: TextAlign.center,
                style: textStyles.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        )
      else
        AppSurfaceCard(
          color: colorScheme.surfaceContainerLowest,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _buildEntries(context, state.entries).toList(),
          ),
        ),
      if (state.isLoadingMore)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Center(
            child: SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        )
      else if (state.loadMoreErrorMessage case final message?)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: AppErrorBanner(
            message: message,
            onRetry: () => unawaited(cubit.loadMore()),
          ),
        ),
      const SizedBox(height: AppSpacing.xl),
      Text(
        '1 credit = ₱1 · ${summary.bookingFee} credits per booking.',
        textAlign: TextAlign.center,
        style: textStyles.bodySmall?.tabular.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    ];
  }

  Iterable<Widget> _buildEntries(
    BuildContext context,
    List<CreditEntry> entries,
  ) sync* {
    final dividerColor = context.colorScheme.outlineVariant;
    for (final (index, entry) in entries.indexed) {
      if (index > 0) {
        yield Divider(
          height: 1,
          indent: AppSpacing.lg,
          endIndent: AppSpacing.lg,
          color: dividerColor,
        );
      }
      yield CreditEntryTile(key: ValueKey<int>(entry.id), entry: entry);
    }
  }
}
