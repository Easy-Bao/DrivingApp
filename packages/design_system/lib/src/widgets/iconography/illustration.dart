import 'package:design_system/src/widgets/motion/pressable.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

enum AppIllustration {
  announcement('announcement'),
  caughtUp('caught_up'),
  driverNoResponse('driver_no_response'),
  driverNotFound('driver_not_found'),
  mapRoute('map_route'),
  mapUnavailable('map_unavailable'),
  messages('messages'),
  notifications('notifications'),
  offline('offline'),
  ratings('ratings'),
  savedPlaces('saved_places'),
  search('search'),
  secureSignIn('secure_sign_in'),
  wallet('wallet');

  const AppIllustration(this._asset);

  final String _asset;
}

class const AppIllustrationPicture(
  this.illustration, {
  super.key,
  this.height = _defaultHeight,
}) extends StatelessWidget {
  static const _defaultHeight = 96.0;
  static const _compactScreenHeight = 700.0;
  static const _compactScale = 0.72;

  final AppIllustration illustration;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isCompact =
        height >= _defaultHeight &&
        (MediaQuery.sizeOf(context).height < _compactScreenHeight ||
            MediaQuery.textScalerOf(context).scale(1) > 1.5);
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
