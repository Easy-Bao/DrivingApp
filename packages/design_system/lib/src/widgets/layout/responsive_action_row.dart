import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:material_ui/material_ui.dart';

/// Returns true when every label fits on a single line inside [maxCellWidth]
/// under the active text scale and directionality.
bool appLabelsFitSingleLine(
  BuildContext context, {
  required List<String> labels,
  required double maxCellWidth,
  TextStyle? style,
  double horizontalAllowance = AppSpacing.lg * 2 + 12,
}) {
  if (maxCellWidth <= horizontalAllowance) return false;
  final resolvedStyle = DefaultTextStyle.of(context).style
      .merge(style ?? context.textStyles.labelLarge);
  final textScaler = MediaQuery.textScalerOf(context);
  final textDirection = Directionality.of(context);
  final availableTextWidth = maxCellWidth - horizontalAllowance;

  for (final label in labels) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: resolvedStyle),
      maxLines: 1,
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout();
    final fits = painter.width.ceilToDouble() <= availableTextWidth;
    painter.dispose();
    if (!fits) return false;
  }
  return true;
}

/// Arranges a primary and secondary action side by side when both labels fit on
/// a single line, and stacks them full-width before either label wraps.
class const AppResponsiveActionRow({
  super.key,
  required this.primary,
  required this.secondary,
  required this.primaryLabel,
  required this.secondaryLabel,
  this.labelStyle,
  this.spacing = AppSpacing.md,
  this.stackedSpacing = AppSpacing.sm,
  this.horizontalPaddingPerButton = AppSpacing.lg * 2 + 12,
  this.minSideBySideWidth = 260,
  this.reverseInRow = true,
}) extends StatelessWidget {
  final Widget primary;
  final Widget secondary;
  final String primaryLabel;
  final String secondaryLabel;
  final TextStyle? labelStyle;
  final double spacing;
  final double stackedSpacing;
  final double horizontalPaddingPerButton;
  final double minSideBySideWidth;
  final bool reverseInRow;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = (constraints.maxWidth - spacing) / 2;
        final fitsSideBySide =
            constraints.maxWidth >= minSideBySideWidth &&
            appLabelsFitSingleLine(
              context,
              labels: [primaryLabel, secondaryLabel],
              maxCellWidth: cellWidth,
              style: labelStyle,
              horizontalAllowance: horizontalPaddingPerButton,
            );

        if (!fitsSideBySide) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              primary,
              SizedBox(height: stackedSpacing),
              secondary,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: reverseInRow ? secondary : primary),
            SizedBox(width: spacing),
            Expanded(child: reverseInRow ? primary : secondary),
          ],
        );
      },
    );
  }
}
