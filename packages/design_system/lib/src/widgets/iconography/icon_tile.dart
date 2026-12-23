import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:material_ui/material_ui.dart';

/// Leading square for places, trips and other things. People use a circle, so
/// the two stay easy to tell apart in a list.
class const AppIconTile(
  this.icon, {
  super.key,
  this.size = 44,
  this.color,
  this.backgroundColor,
  this.picture,
}) extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;
  final Color? backgroundColor;
  final Widget? picture;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: backgroundColor ?? colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(
              size >= 44 ? AppRadius.md : AppRadius.sm,
            ),
          ),
          child: Center(
            child:
                picture ??
                AppIcon(icon, size: size / 2, color: color ?? colors.onSurface),
          ),
        ),
      ),
    );
  }
}
