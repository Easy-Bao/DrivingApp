import 'package:maps/src/data/datasources/location_service.dart';
import 'package:maps/src/data/services/access_state_monitor.dart';
import 'package:maps/src/domain/repositories/location_access_repository.dart';

final class DeviceLocationAccessRepository implements LocationAccessRepository {
  final _monitor = AccessStateMonitor<LocationAccessState>(
    stateChanges: () => LocationService.accessStateChanges,
    readState: LocationService.getAccessState,
  );

  @override
  Stream<LocationAccessState> get accessStateChanges => _monitor.changes;

  @override
  Future<LocationAccessState> startMonitoring() => _monitor.start();

  @override
  Future<LocationAccessState> refresh() => _monitor.refresh();

  @override
  Future<LocationAccessState> requestPermission() async {
    await LocationService.requestPermission();
    return refresh();
  }

  @override
  Future<LocationAccessState> requestLocationService() async {
    await LocationService.requestLocationService();
    return refresh();
  }

  @override
  Future<bool> openAppSettings() => LocationService.openAppSettings();

  @override
  Future<void> dispose() async {
    await _monitor.dispose();
  }
}
