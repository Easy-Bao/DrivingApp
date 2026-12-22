import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const FindingDriverSheet({
  super.key,
  required this.child,
  this.maxHeightFactor = 0.72,
}) extends StatelessWidget {
  final Widget child;
  final double maxHeightFactor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        boxShadow: [
          BoxShadow(
            color: AppPalette.keyShadow,
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
          BoxShadow(
            color: AppPalette.ambientShadow,
            blurRadius: 20,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Material(
        color: colors.surfaceContainerLowest,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class const FindingDriverSheetHeader({
  super.key,
  required this.title,
  this.subtitle,
  this.trailing,
}) extends StatelessWidget {
  final Widget title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final details = subtitle;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DefaultTextStyle.merge(
                  style: findingDriverTitleStyle(context),
                  child: title,
                ),
                if (details != null && details.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    details,
                    style: context.textStyles.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing case final trailing?) ...[
            const SizedBox(width: AppSpacing.md),
            trailing,
          ],
        ],
      ),
    );
  }
}

TextStyle? findingDriverTitleStyle(BuildContext context) {
  return context.textStyles.titleLarge?.copyWith(
    color: context.colorScheme.onSurface,
    letterSpacing: -0.3,
  );
}
