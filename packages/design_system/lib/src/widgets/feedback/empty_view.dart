import 'package:design_system/src/theme/quiet_button_style.dart';
import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/iconography/icon_tile.dart';
import 'package:material_ui/material_ui.dart';

class const AppEmptyView({
  super.key,
  required this.title,
  required this.message,
  this.icon,
  this.actionLabel,
  this.actionKey,
  this.onAction,
  this.padding = const EdgeInsets.all(AppSpacing.xxl),
}) extends StatelessWidget {
  static const _maximumWidth = 300.0;

  final String title;
  final String message;
  final IconData? icon;
  final String? actionLabel;
  final Key? actionKey;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;
    final actionLabel = this.actionLabel;
    final onAction = this.onAction;
    return Center(
      child: SingleChildScrollView(
        primary: false,
        padding: padding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maximumWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon case final icon?) ...[
                AppIconTile(icon, size: 56),
                const SizedBox(height: AppSpacing.xl),
              ],
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: textStyles.titleLarge?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  key: actionKey,
                  onPressed: onAction,
                  style: AppQuietInteraction.textButtonStyle(colors),
                  child: Text(actionLabel, textAlign: TextAlign.center),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
