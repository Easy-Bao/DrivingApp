import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const AccountDetailRow({
  super.key,
  required this.icon,
  required this.label,
  required this.value,
  this.leading,
  this.useTabular = false,
}) extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Widget? leading;
  final bool useTabular;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final isEmpty = value.trim().isEmpty;
    final baseValueStyle =
        (useTabular ? textStyles.bodyLarge?.tabular : textStyles.bodyLarge)
            ?.copyWith(
              color: isEmpty
                  ? colorScheme.onSurfaceVariant
                  : colorScheme.onSurface,
            );

    return Semantics(
      readOnly: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: ExcludeSemantics(
                child:
                    leading ??
                    AppIcon(icon, size: 24, color: colorScheme.onSurface),
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: textStyles.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(isEmpty ? 'Not provided' : value, style: baseValueStyle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
