import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/retained_map.dart';

/// Camera callbacks for the page currently showing the pin map. A parked map
/// uses [MapPinMapConfig.parked], so camera events while hidden are ignored.
final class const MapPinMapConfig({
  required this.latitude,
  required this.longitude,
  this.onMapCreated,
  this.onCameraChanged,
  this.onMapIdle,
}) {
  final double latitude;
  final double longitude;
  final ValueChanged<AppMapController>? onMapCreated;
  final ValueChanged<AppMapController>? onCameraChanged;
  final ValueChanged<AppMapController>? onMapIdle;

  MapPinMapConfig get parked =>
      MapPinMapConfig(latitude: latitude, longitude: longitude);
}

final class MapPinMapRetention extends RetainedMap<MapPinMapConfig> {
  @override
  Widget buildView(MapPinMapConfig config) => _MapPinMapView(config: config);
}

class const MapPinMap({super.key, required this.config, this.retention})
    extends StatelessWidget {
  final MapPinMapConfig config;
  final MapPinMapRetention? retention;

  @override
  Widget build(BuildContext context) {
    final retention = this.retention;
    if (retention == null) return _MapPinMapView(config: config);
    return RetainedMapPresenter<MapPinMapConfig>(
      retention: retention,
      config: config,
      parkedConfig: config.parked,
    );
  }
}

class const _MapPinMapView({required this.config}) extends StatefulWidget {
  final MapPinMapConfig config;

  @override
  State<_MapPinMapView> createState() => _MapPinMapViewState();
}

class _MapPinMapViewState extends State<_MapPinMapView> {
  late final _map = MapProvider.buildMapView(
    latitude: widget.config.latitude,
    longitude: widget.config.longitude,
    zoom: 15,
    onMapCreated: _onMapCreated,
    onCameraChanged: (controller) =>
        widget.config.onCameraChanged?.call(controller),
    onMapIdle: (controller) => widget.config.onMapIdle?.call(controller),
  );

  AppMapController? _controller;

  void _onMapCreated(AppMapController controller) {
    _controller = controller;
    widget.config.onMapCreated?.call(controller);
  }

  /// A warm map was created for an earlier page. Handing its controller to
  /// the page that just claimed it lets that page centre the camera without
  /// waiting for a native creation callback that will never fire again.
  @override
  void didUpdateWidget(_MapPinMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final onMapCreated = widget.config.onMapCreated;
    final controller = _controller;
    if (controller == null ||
        onMapCreated == null ||
        onMapCreated == oldWidget.config.onMapCreated) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.config.onMapCreated == onMapCreated) {
        onMapCreated(controller);
      }
    });
  }

  @override
  Widget build(BuildContext context) => _map;
}
