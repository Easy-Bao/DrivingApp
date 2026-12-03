import 'package:flutter_test/flutter_test.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/pages/finding_driver_page.dart';

void main() {
  test('allows only one home navigation while cancellation is settling', () {
    expect(
      shouldStartFindingDriverHomeNavigation(
        isMounted: true,
        isNavigationInFlight: false,
      ),
      isTrue,
    );
    expect(
      shouldStartFindingDriverHomeNavigation(
        isMounted: true,
        isNavigationInFlight: true,
      ),
      isFalse,
    );
    expect(
      shouldStartFindingDriverHomeNavigation(
        isMounted: false,
        isNavigationInFlight: false,
      ),
      isFalse,
    );
  });

  test('parses route duration strings including hours and minutes', () {
    expect(parseRouteDurationMinutes('1 hr 15 min'), 75);
    expect(parseRouteDurationMinutes('2 hrs 5 mins'), 125);
    expect(parseRouteDurationMinutes('1 hr'), 60);
    expect(parseRouteDurationMinutes('12 min'), 12);
    expect(parseRouteDurationMinutes('4.5 mins'), 4.5);
    expect(parseRouteDurationMinutes(''), isNull);
  });

  test('parses route distance strings in kilometers and meters', () {
    expect(parseRouteDistanceKm('2.4 km'), 2.4);
    expect(parseRouteDistanceKm('450 m'), 0.45);
    expect(parseRouteDistanceKm(''), isNull);
  });

  test('a driver matched before the page opened leads to the trip', () {
    expect(
      tripReadyOnOpen(
        const BookingDriverMatched(
          rideId: 'ride-77',
          matchResult: DriverMatchResult(
            driverId: 'driver-7',
            driverName: 'Kuya Ben',
            vehicleType: 'Sedan',
            plateNumber: 'ABC 123',
            proposedFare: 50,
          ),
        ),
      ),
      (rideId: 'ride-77'),
    );
    expect(
      tripReadyOnOpen(
        const BookingRideRecovered(sessionId: 's-1', rideId: 'ride-78'),
      ),
      (rideId: 'ride-78'),
    );
    expect(tripReadyOnOpen(const BookingInitial()), isNull);
  });

  test('back returns to ride selection only before a request is sent', () {
    expect(
      canReturnToRideSelection(hasSentRequest: false, canPop: true),
      isTrue,
    );
    expect(
      canReturnToRideSelection(hasSentRequest: true, canPop: true),
      isFalse,
    );
    expect(
      canReturnToRideSelection(hasSentRequest: false, canPop: false),
      isFalse,
    );
  });
}
