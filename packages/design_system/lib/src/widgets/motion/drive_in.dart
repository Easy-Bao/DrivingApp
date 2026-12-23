import 'package:design_system/src/tokens/motion.dart';
import 'package:material_ui/material_ui.dart';

class const AppDriveIn({super.key, required this.child, this.distance = 72})
    extends StatelessWidget {
  final Widget child;
  final double distance;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 1, end: 0),
    duration: AppMotion.resolveDuration(context, AppMotion.scene),
    curve: AppMotion.easeOut,
    builder: (context, remaining, child) => Transform.translate(
      offset: Offset(distance * remaining, 0),
      child: Opacity(opacity: 1 - remaining, child: child),
    ),
    child: child,
  );
}
