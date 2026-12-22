import 'package:design_system/src/theme/quiet_button_style.dart';
import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/palette.dart';
import 'package:design_system/src/tokens/size.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:material_ui/material_ui.dart';

class const AppMapBackButton({
  super.key,
  required this.onPressed,
  this.tooltip,
  this.semanticLabel,
  this.icon = AppIcons.arrowLeft,
}) extends StatelessWidget {
  final VoidCallback onPressed;
  final String? tooltip;
  final String? semanticLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final resolvedTooltip =
        tooltip ?? MaterialLocalizations.of(context).backButtonTooltip;
    return Tooltip(
      message: resolvedTooltip,
      excludeFromSemantics: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppPalette.keyShadow,
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
            BoxShadow(
              color: AppPalette.ambientShadow,
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: colors.surfaceContainerLowest,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: Semantics(
            button: true,
            label: semanticLabel ?? 'Back',
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              enableFeedback: false,
              splashFactory: NoSplash.splashFactory,
              overlayColor: AppQuietInteraction.focusOverlay(colors.primary),
              child: SizedBox(
                width: AppSize.minimumTouchTarget,
                height: AppSize.minimumTouchTarget,
                child: Center(
                  child: AppIcon(icon, size: 20, color: colors.onSurface),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
