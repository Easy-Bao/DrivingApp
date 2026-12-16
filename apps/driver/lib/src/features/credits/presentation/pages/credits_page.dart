import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/presentation/bloc/credits_cubit.dart';
import 'package:driver/src/features/credits/presentation/bloc/credits_state.dart';
import 'package:driver/src/features/credits/presentation/widgets/credit_sections.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const CreditsPage({super.key, this.onBack}) extends StatelessWidget {
  static const _loadingSummary = CreditSummary(
    balance: 100,
    bookingFee: 5,
    canTakeBookings: true,
  );
  static const _loadMoreExtent = 320.0;

  final VoidCallback? onBack;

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
                    state.hasMore) {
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
      const SizedBox(height: AppSpacing.xxl),
      const CreditSectionTitle('History'),
      const SizedBox(height: AppSpacing.xs),
      if (state.entries.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Text(
            'No credit activity yet.',
            style: context.textStyles.bodyMedium?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        )
      else
        ..._buildEntries(context, state.entries),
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
    ];
  }

  Iterable<Widget> _buildEntries(
    BuildContext context,
    List<CreditEntry> entries,
  ) sync* {
    for (final (index, entry) in entries.indexed) {
      if (index > 0) {
        yield Divider(height: 1, color: context.colorScheme.outlineVariant);
      }
      yield CreditEntryTile(key: ValueKey<int>(entry.id), entry: entry);
    }
  }
}
