import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/booking/booking.dart';

abstract interface class DriverRepository() {
  Future<Result<List<Driver>, Failure>> getNearbyDrivers({
    required double lat,
    required double lng,
  });

  Future<void> continueSearchInBackground({
    required double lat,
    required double lng,
  });

  Future<void> stopBackgroundSearch();
}

extension DriverRepositoryResultApi on DriverRepository {
  Future<Result<List<Driver>, DomainFailure>> getNearbyDriversResult({
    required double lat,
    required double lng,
  }) => captureResult(
    () => getNearbyDrivers(lat: lat, lng: lng),
    message: 'Unable to check drivers. Try again.',
  );
}
