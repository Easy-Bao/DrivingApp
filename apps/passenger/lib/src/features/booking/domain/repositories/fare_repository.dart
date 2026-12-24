import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/booking/booking.dart';

abstract interface class FareRepository() {
  Future<Result<FareEstimate, Failure>> estimateFare({
    required double distanceKm,
    required double durationMinutes,
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
    FareDiscount discount = FareDiscount.none,
    int passengerCount = 1,
  });
}
