import 'package:design_system/src/theme/quiet_button_style.dart';
import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:material_ui/material_ui.dart';

class const AppSectionHeader(
  this.title, {
  super.key,
  this.trailing,
  this.actionLabel,
  this.onAction,
}) extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final String? actionLabel;
  final VoidCallback? onAction;

  this : assert((actionLabel == null) == (onAction == null));

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final actionLabel = this.actionLabel;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: context.textStyles.titleMedium?.copyWith(
                color: colors.onSurface,
              ),
            ),
          ),
        ),
        if (trailing case final trailing?) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing,
        ],
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: AppQuietInteraction.textButtonStyle(
              colors,
              padding: const EdgeInsets.only(left: AppSpacing.md),
              alignment: Alignment.centerRight,
            ),
            child: Text(actionLabel),
          ),
      ],
    );
  }
}
