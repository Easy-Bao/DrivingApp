import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/motion.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:material_ui/material_ui.dart';

class const AppStepProgress({
  super.key,
  required this.completed,
  required this.total,
  required this.label,
}) extends StatelessWidget {
  final int completed;
  final int total;
  final String label;

  this : assert(total > 0), assert(completed >= 0 && completed <= total);

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var index = 0; index < total; index++) ...[
              if (index > 0) const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: AnimatedContainer(
                  duration: AppMotion.resolveDuration(
                    context,
                    AppMotion.standard,
                  ),
                  curve: AppMotion.easeOut,
                  height: AppSpacing.xs,
                  decoration: BoxDecoration(
                    color: index < completed
                        ? colors.primary
                        : colors.outlineVariant,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          liveRegion: true,
          child: Text(
            label,
            style: context.textStyles.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
