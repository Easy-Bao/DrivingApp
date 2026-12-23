import 'package:design_system/src/theme/quiet_button_style.dart';
import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/size.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:design_system/src/widgets/iconography/icon_tile.dart';
import 'package:design_system/src/widgets/layout/responsive_layout.dart';
import 'package:design_system/src/widgets/layout/section_header.dart';
import 'package:material_ui/material_ui.dart';

class const AppSettingsSection({
  super.key,
  required this.label,
  required this.children,
}) extends StatelessWidget {
  static const _dividerIndent = 68.0;

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(label),
        const SizedBox(height: AppSpacing.sm),
        AppSurfaceCard(
          color: context.colorScheme.surfaceContainerHighest,
          showBorder: false,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0)
                  const Divider(
                    height: 1,
                    indent: _dividerIndent,
                    endIndent: AppSpacing.lg,
                  ),
                child,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class const AppSettingsNavigationTile({
  super.key,
  required this.icon,
  required this.title,
  this.subtitle,
  required this.onTap,
}) extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final subtitle = this.subtitle;
    final isGrouped =
        context.findAncestorWidgetOfExactType<AppSettingsSection>() != null;

    return Semantics(
      button: true,
      label: subtitle == null ? title : '$title. $subtitle',
      child: InkWell(
        key: ValueKey<String>('settings-destination-$title'),
        onTap: onTap,
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        overlayColor: AppQuietInteraction.focusOverlay(colorScheme.primary),
        borderRadius: BorderRadius.circular(
          isGrouped ? AppRadius.lg : AppRadius.md,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSize.minimumTouchTarget + AppSpacing.sm,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isGrouped ? AppSpacing.lg : 0,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                AppIconTile(
                  icon,
                  size: 40,
                  backgroundColor: isGrouped
                      ? colorScheme.surfaceContainerLowest
                      : null,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          style: textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurface,
                            height: 1.3,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                ExcludeSemantics(
                  child: AppIcon(
                    AppIcons.chevronRight,
                    size: 17,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
