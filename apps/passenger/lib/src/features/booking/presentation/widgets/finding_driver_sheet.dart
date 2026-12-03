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
    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      elevation: 4,
      shadowColor: colors.onSurface.withValues(alpha: 0.08),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
          ),
          child: child,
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
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );
}
