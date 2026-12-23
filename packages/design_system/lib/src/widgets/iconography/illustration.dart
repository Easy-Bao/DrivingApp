import 'package:design_system/src/widgets/motion/pressable.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

enum AppIllustration {
  caughtUp('caught_up'),
  emptyBox('empty_box'),
  emptyList('empty_list'),
  mapRoute('map_route'),
  messages('messages'),
  offline('offline'),
  savedPlaces('saved_places'),
  search('search'),
  secureSignIn('secure_sign_in');

  const AppIllustration(this._asset);

  final String _asset;
}

class const AppIllustrationPicture(
  this.illustration, {
  super.key,
  this.height = 132,
}) extends StatelessWidget {
  static const _compactScreenHeight = 640.0;
  static const _compactScale = 0.72;

  final AppIllustration illustration;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isCompact =
        MediaQuery.sizeOf(context).height < _compactScreenHeight ||
        MediaQuery.textScalerOf(context).scale(1) > 1.5;
    return AppEntranceTransition(
      alignment: Alignment.bottomCenter,
      child: SvgPicture.asset(
        'assets/illustrations/${illustration._asset}.svg',
        package: 'design_system',
        height: isCompact ? height * _compactScale : height,
        excludeFromSemantics: true,
      ),
    );
  }
}
