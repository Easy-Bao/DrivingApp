import 'package:flutter_test/flutter_test.dart';
import 'package:passenger/src/features/booking/presentation/pages/map_pin_page.dart';

void main() {
  test('keeps pickup copy for the booking map-pin flow', () {
    expect(MapPinFlow.pickup.locationLabel, 'Pickup');
    expect(MapPinFlow.pickup.confirmationLabel, 'Confirm pickup');
  });

  test('identifies the destination map-pin flow', () {
    expect(MapPinFlow.destination.locationLabel, 'Destination');
    expect(MapPinFlow.destination.confirmationLabel, 'Confirm destination');
  });

  test('identifies the saved-place map-pin flow', () {
    expect(MapPinFlow.savedPlace.locationLabel, 'Saved place');
    expect(MapPinFlow.savedPlace.confirmationLabel, 'Use this location');
  });
}
