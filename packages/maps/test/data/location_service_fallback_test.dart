import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maps/maps.dart';

class _Geolocator extends GeolocatorPlatform {
  Position? next;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    final position = next;
    if (position == null) throw const PositionUpdateException('No fix');
    return position;
  }
}

Position _fixAt(DateTime timestamp) => Position(
  latitude: 7.828,
  longitude: 123.434,
  timestamp: timestamp,
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Geolocator geolocator;
  final original = GeolocatorPlatform.instance;

  setUp(() {
    geolocator = _Geolocator();
    GeolocatorPlatform.instance = geolocator;
  });
  tearDown(() => GeolocatorPlatform.instance = original);

  test('falls back to a recent fix when a new one fails', () async {
    final recent = _fixAt(DateTime.now().subtract(const Duration(seconds: 30)));
    geolocator.next = recent;
    expect(await LocationService.getCurrentPosition(), recent);

    geolocator.next = null;
    expect(await LocationService.getCurrentPosition(), recent);
  });

  test('does not fall back to a fix older than two minutes', () async {
    geolocator.next = _fixAt(
      DateTime.now().subtract(const Duration(minutes: 3)),
    );
    expect(await LocationService.getCurrentPosition(), isNotNull);

    geolocator.next = null;
    expect(await LocationService.getCurrentPosition(), isNull);
  });
}
