import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const RideChoiceTile({
  super.key,
  required this.label,
  required this.onTap,
  this.selected = false,
  this.tabular = false,
  this.pill = false,
}) extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final bool tabular;
  final bool pill;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final radius = BorderRadius.circular(AppRadius.md);
    final textStyle =
        ((pill
                    ? context.textStyles.labelLarge
                    : context.textStyles.titleSmall) ??
                DefaultTextStyle.of(context).style)
            .copyWith(color: selected ? colors.onPrimary : colors.onSurface);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          overlayColor: AppQuietInteraction.focusOverlay(
            colors.primary,
            alpha: 0.08,
          ),
          child: AnimatedContainer(
            duration: AppMotion.resolveDuration(context, AppMotion.fast),
            curve: AppMotion.easeOut,
            constraints: BoxConstraints(
              minHeight: pill
                  ? AppSize.minimumTouchTarget
                  : AppSize.controlHeight,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: pill ? AppSpacing.lg : AppSpacing.sm,
              vertical: pill ? 14 : AppSpacing.sm,
            ),
            alignment: pill ? null : Alignment.center,
            decoration: BoxDecoration(
              color: selected ? colors.primary : colors.surfaceContainerHighest,
              borderRadius: radius,
            ),
            child: AnimatedDefaultTextStyle(
              duration: AppMotion.resolveDuration(context, AppMotion.fast),
              curve: AppMotion.easeOut,
              style: tabular ? textStyle.tabular : textStyle,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const RideChoiceGrid({
  super.key,
  required this.columns,
  required this.children,
}) extends StatelessWidget {
  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: AppSpacing.sm));
      rows.add(
        Row(
          children: [
            for (var i = start; i < start + columns; i++) ...[
              if (i > start) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: i < children.length ? children[i] : const SizedBox(),
              ),
            ],
          ],
        ),
      );
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }
}
