import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:material_ui/material_ui.dart';

class const AppLabeledDivider({super.key, required this.label})
    extends StatelessWidget {
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final line = Expanded(
      child: Divider(height: 1, color: colors.outlineVariant),
    );
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            label,
            style: context.textStyles.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        line,
      ],
    );
  }
}
