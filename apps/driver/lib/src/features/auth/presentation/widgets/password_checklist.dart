import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const PasswordChecklist({
  super.key,
  required this.isLongEnough,
  required this.isHardToGuess,
}) extends StatelessWidget {
  final bool isLongEnough;
  final bool isHardToGuess;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Requirement(label: 'At least 8 characters', isMet: isLongEnough),
      const SizedBox(height: AppSpacing.xs),
      _Requirement(
        label: 'Not a common word, or your name, email or number',
        isMet: isHardToGuess,
      ),
    ],
  );
}

class const _Requirement({required this.label, required this.isMet})
    extends StatelessWidget {
  final String label;
  final bool isMet;

  @override
  Widget build(BuildContext context) {
    final color = isMet
        ? context.semanticColors.success
        : context.colorScheme.onSurfaceVariant;
    return Semantics(
      checked: isMet,
      label: label,
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: AppIcon(
              isMet ? AppIcons.checkCircle : AppIcons.circleEmpty,
              size: 16,
              color: color,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: context.textStyles.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
