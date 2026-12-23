import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/performance/presentation/bloc/ride_ratings_cubit.dart';
import 'package:driver/src/features/performance/presentation/bloc/ride_ratings_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class const RideRatingsSection({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<RideRatingsCubit, RideRatingsState>(
        builder: (context, state) {
          final ratings = state.ratings;
          final errorMessage = state.errorMessage;
          if (ratings.isEmpty && errorMessage == null) {
            return const SizedBox.shrink();
          }
          final cubit = BlocProvider.of<RideRatingsCubit>(context);
          return Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppSectionHeader('Rated rides'),
                const SizedBox(height: AppSpacing.xs),
                for (final (index, rating) in ratings.indexed) ...[
                  if (index > 0)
                    Divider(
                      height: 1,
                      color: context.colorScheme.outlineVariant,
                    ),
                  MergeSemantics(
                    child: AppReviewTile(
                      authorName: rating.passengerName,
                      rating: rating.rating,
                      comment: rating.comment,
                      dateLabel: rating.displayDate,
                    ),
                  ),
                ],
                if (errorMessage != null)
                  AppErrorBanner(
                    message: errorMessage,
                    onRetry: () => unawaited(cubit.retry()),
                  )
                else if (state.hasMore)
                  TextButton(
                    key: const ValueKey<String>('driver-ratings-more'),
                    onPressed: state.isLoading
                        ? null
                        : () => unawaited(cubit.loadMore()),
                    style: AppQuietInteraction.textButtonStyle(
                      context.colorScheme,
                      foregroundColor: context.colorScheme.onSurface,
                    ),
                    child: Text(state.isLoading ? 'Loading…' : 'Show more'),
                  ),
              ],
            ),
          );
        },
      );
}
