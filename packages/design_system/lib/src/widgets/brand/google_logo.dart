import 'package:design_system/src/widgets/iconography/app_svg.dart';
import 'package:material_ui/material_ui.dart';

class const GoogleLogo({super.key, this.size = 22}) extends StatelessWidget {
  final double size;

  @override
  Widget build(BuildContext context) {
    return AppSvg(
      'logo/google',
      width: size,
      height: size,
      semanticsLabel: 'Google',
      errorBuilder: (context, error, stackTrace) => Icon(
        Icons.g_mobiledata,
        size: size,
        color: Theme.of(context).colorScheme.onSurface,
        semanticLabel: 'Google',
      ),
    );
  }
}
