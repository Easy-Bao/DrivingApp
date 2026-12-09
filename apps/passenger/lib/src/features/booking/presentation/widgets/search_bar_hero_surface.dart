import 'package:material_ui/material_ui.dart';

class SearchBarHeroSurface extends StatelessWidget {
  const SearchBarHeroSurface({
    super.key,
    required this.borderRadius,
    required this.color,
    required this.borderColor,
    required this.child,
  });

  final BorderRadius borderRadius;
  final Color color;
  final Color borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
