import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const DriverAvatarButton({
  super.key,
  required this.driverName,
  required this.onPressed,
  required this.child,
}) extends StatelessWidget {
  final String driverName;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final onPressed = this.onPressed;
    if (onPressed == null) return ExcludeSemantics(child: child);
    return Semantics(
      container: true,
      button: true,
      label: 'View profile of $driverName',
      onTap: onPressed,
      excludeSemantics: true,
      child: AppPressable(
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          overlayColor: AppQuietInteraction.focusOverlay(
            context.colorScheme.primary,
          ),
          child: child,
        ),
      ),
    );
  }
}
