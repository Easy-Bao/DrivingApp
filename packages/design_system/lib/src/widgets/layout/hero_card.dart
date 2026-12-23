import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/layout/responsive_layout.dart';
import 'package:material_ui/material_ui.dart';

class const AppHeroCard({
  super.key,
  required this.child,
  this.padding = const EdgeInsets.all(AppSpacing.xl),
}) extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return AppSurfaceCard(
      color: colors.primary,
      showBorder: false,
      radius: AppRadius.xl,
      padding: padding,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: colors.onPrimary),
        child: IconTheme.merge(
          data: IconThemeData(color: colors.onPrimary),
          child: child,
        ),
      ),
    );
  }
}
