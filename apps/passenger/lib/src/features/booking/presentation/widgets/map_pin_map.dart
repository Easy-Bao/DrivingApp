import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';

final class const MapPinMapConfig({
  required this.latitude,
  required this.longitude,
  this.onMapCreated,
  this.onCameraChanged,
  this.onMapIdle,
  this.onPoiTap,
}) {
  final double latitude;
  final double longitude;
  final ValueChanged<AppMapController>? onMapCreated;
  final ValueChanged<AppMapController>? onCameraChanged;
  final ValueChanged<AppMapController>? onMapIdle;
  final ValueChanged<Place>? onPoiTap;
}

class const MapPinMap({super.key, required this.config})
    extends StatelessWidget {
  final MapPinMapConfig config;

  @override
  Widget build(BuildContext context) => MapProvider.buildMapView(
    latitude: config.latitude,
    longitude: config.longitude,
    zoom: 15,
    onMapCreated: config.onMapCreated,
    onCameraChanged: config.onCameraChanged,
    onMapIdle: config.onMapIdle,
    onPoiTap: config.onPoiTap,
  );
}
