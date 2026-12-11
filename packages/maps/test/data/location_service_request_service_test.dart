import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maps/maps.dart';

class _Geolocator extends GeolocatorPlatform {
  _Geolocator(this.permission);

  LocationPermission permission;
  int settingsOpened = 0;
  int positionRequests = 0;
  int permissionRequests = 0;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    permissionRequests++;
    return permission;
  }

  @override
  Future<bool> isLocationServiceEnabled() async => false;

  @override
  Future<bool> openAppSettings() async {
    settingsOpened++;
    return true;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    positionRequests++;
    throw const LocationServiceDisabledException();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final original = GeolocatorPlatform.instance;
  tearDown(() => GeolocatorPlatform.instance = original);

  test('opens app settings when permission is permanently denied and location is off', () async {
    final geolocator = _Geolocator(LocationPermission.deniedForever);
    GeolocatorPlatform.instance = geolocator;

    await LocationService.requestLocationService();

    expect(geolocator.settingsOpened, 1);
    expect(geolocator.positionRequests, 0);
  });

  test(
    'asks the device to turn on location when permission is granted',
    () async {
      final geolocator = _Geolocator(LocationPermission.whileInUse);
      GeolocatorPlatform.instance = geolocator;

      await LocationService.requestLocationService();

      expect(geolocator.positionRequests, 1);
      expect(geolocator.settingsOpened, 0);
    },
  );

  test('asks for permission first and stops when it is refused', () async {
    final geolocator = _Geolocator(LocationPermission.denied);
    GeolocatorPlatform.instance = geolocator;

    await LocationService.requestLocationService();

    expect(geolocator.permissionRequests, 1);
    expect(geolocator.positionRequests, 0);
    expect(geolocator.settingsOpened, 0);
  });
}
