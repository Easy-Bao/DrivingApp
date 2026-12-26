import 'package:design_system/src/theme/quiet_button_style.dart';
import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/iconography/icon_tile.dart';
import 'package:design_system/src/widgets/iconography/illustration.dart';
import 'package:material_ui/material_ui.dart';

class const AppEmptyView({
  super.key,
  required this.title,
  required this.message,
  this.icon,
  this.illustration,
  this.picture,
  this.actionLabel,
  this.actionKey,
  this.onAction,
  this.alignment = Alignment.center,
  this.padding = const EdgeInsets.all(AppSpacing.xxl),
}) extends StatelessWidget {
  static const maximumWidth = 300.0;

  final String title;
  final String message;
  final IconData? icon;
  final AppIllustration? illustration;
  final Widget? picture;
  final String? actionLabel;
  final Key? actionKey;
  final VoidCallback? onAction;
  final AlignmentGeometry alignment;
  final EdgeInsetsGeometry padding;

  Widget? get _visual => switch ((picture, illustration, icon)) {
    (final picture?, _, _) => picture,
    (_, final illustration?, _) => AppIllustrationPicture(illustration),
    (_, _, final icon?) => AppIconTile(icon, size: 56),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;
    final actionLabel = this.actionLabel;
    final onAction = this.onAction;
    return Align(
      alignment: alignment,
      heightFactor: alignment == Alignment.center ? null : 1.0,
      child: SingleChildScrollView(
        primary: false,
        padding: padding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maximumWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_visual case final visual?) ...[
                visual,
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
