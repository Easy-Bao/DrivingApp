import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

class const AppVehiclePicture._(this._asset, this.width, this._aspectRatio)
    extends StatelessWidget {
  final String _asset;
  final double width;
  final double _aspectRatio;

  static const _assets = {'baobao': 'bao_bao', 'tricycle': 'tricycle'};
  static final _notLetters = RegExp('[^a-z]');

  static AppVehiclePicture? of(String? vehicleType, {double width = 34}) {
    final asset = assetName(vehicleType);
    return asset == null ? null : AppVehiclePicture._(asset, width, 170 / 128);
  }

  /// The greyed out vehicle of a trip that was cancelled.
  static AppVehiclePicture? cancelled(
    String? vehicleType, {
    double size = 40,
  }) => _withBadge(vehicleType, 'cancelled', size);

  /// The vehicle of a finished trip, with a check mark.
  static AppVehiclePicture? completed(
    String? vehicleType, {
    double size = 40,
  }) => _withBadge(vehicleType, 'completed', size);

  static AppVehiclePicture? _withBadge(
    String? vehicleType,
    String badge,
    double size,
  ) {
    final asset = assetName(vehicleType);
    return asset == null
        ? null
        : AppVehiclePicture._('${asset}_$badge', size, 1);
  }

  static String? assetName(String? vehicleType) =>
      _assets[vehicleType?.toLowerCase().replaceAll(_notLetters, '')];

  /// The vehicle seen from above, facing north.
  ///
  /// The caller must dispose the returned picture.
  static Future<PictureInfo?> loadMapMarker(String? vehicleType) async {
    final asset = assetName(vehicleType);
    if (asset == null) return null;
    return vg.loadPicture(
      SvgAssetLoader(
        'assets/vehicles/${asset}_marker.svg',
        packageName: 'design_system',
      ),
      null,
    );
  }

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/vehicles/$_asset.svg',
    package: 'design_system',
    width: width,
    height: width / _aspectRatio,
    excludeFromSemantics: true,
  );
}
