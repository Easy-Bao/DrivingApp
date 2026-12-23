import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/theme/typography.dart';
import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:material_ui/material_ui.dart';

class AppReviewTile extends StatelessWidget {
  const AppReviewTile({
    super.key,
    required this.authorName,
    required this.rating,
    this.comment = '',
    this.dateLabel = '',
  });

  final String authorName;
  final double rating;
  final String comment;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;
    final ratingLabel = rating.toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  authorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyles.titleSmall?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                dateLabel,
                style: textStyles.labelSmall?.tabular.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Semantics(
            label: '$ratingLabel out of 5 stars',
            excludeSemantics: true,
            child: Row(
              children: [
                for (var star = 1; star <= 5; star++)
                  AppIcon(
                    rating < star && rating >= star - 0.5
                        ? AppIcons.starHalf
                        : AppIcons.starFilled,
                    color: rating >= star - 0.5
                        ? context.semanticColors.rating
                        : colors.outlineVariant,
                    size: 14,
                  ),
                const SizedBox(width: 6),
                Text(
                  ratingLabel,
                  style: textStyles.labelSmall?.tabular.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              comment,
              style: textStyles.bodySmall?.copyWith(
                height: 1.45,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
