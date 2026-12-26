import 'package:design_system/src/tokens/size.dart';
import 'package:design_system/src/widgets/iconography/app_svg.dart';
import 'package:design_system/src/widgets/motion/pressable.dart';
import 'package:material_ui/material_ui.dart';

enum AppIllustration {
  announcement('announcement', 120 / 120),
  caughtUp('caught_up', 1235.0 / 1242.5),
  driverNoResponse('driver_no_response', 180 / 180),
  driverNotFound('driver_not_found', 180 / 180),
  mapRoute('map_route', 1955.0 / 2405.0),
  mapUnavailable('map_unavailable', 232 / 218),
  messages('messages', 466.1 / 390.9),
  notifications('notifications', 350 / 356),
  offline('offline', 1260.0 / 972.5),
  ratings('ratings', 400 / 250),
  savedPlaces('saved_places', 1095.3 / 1150.5),
  search('search', 678.1 / 505.2),
  secureSignIn('secure_sign_in', 1107.5 / 1197.5),
  wallet('wallet', 420 / 330);

  const AppIllustration(this._asset, this.aspectRatio);

  final String _asset;

  /// Width-to-height ratio of the source SVG viewBox.
  final double aspectRatio;
}

class const AppIllustrationPicture(
  this.illustration, {
  super.key,
  this.height,
  this.maxSize = AppSize.illustrationSize,
}) extends StatelessWidget {
  static const _compactScreenHeight = 700.0;
  static const _compactScale = 0.72;

  final AppIllustration illustration;
  final double? height;
  final double maxSize;

  @override
  Widget build(BuildContext context) {
    final isCompactScreen =
        MediaQuery.sizeOf(context).height < _compactScreenHeight ||
        MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final explicitHeight = height;
    final double? resolvedWidth;
    final double resolvedHeight;
    if (explicitHeight != null) {
      resolvedWidth = null;
      resolvedHeight =
          explicitHeight >= AppSize.illustrationSize && isCompactScreen
          ? explicitHeight * _compactScale
          : explicitHeight;
    } else {
      final resolvedMaxSize =
          maxSize >= AppSize.illustrationSize && isCompactScreen
          ? maxSize * _compactScale
          : maxSize;
      final ratio = illustration.aspectRatio;
      resolvedWidth = ratio >= 1 ? resolvedMaxSize : resolvedMaxSize * ratio;
      resolvedHeight = ratio >= 1 ? resolvedMaxSize / ratio : resolvedMaxSize;
    }
    return AppEntranceTransition(
      alignment: Alignment.bottomCenter,
      child: AppSvg(
        'illustrations/${illustration._asset}',
        width: resolvedWidth,
        height: resolvedHeight,
      ),
    );
  }
}
