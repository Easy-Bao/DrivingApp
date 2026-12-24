import 'package:flutter_test/flutter_test.dart';
import 'package:passenger/src/features/booking/domain/entities/booking_session_request.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_discount.dart';
import 'package:passenger/src/features/booking/domain/entities/payment_method.dart';

void main() {
  BookingSessionRequest request({
    FareDiscount discount = FareDiscount.none,
    int passengerCount = 1,
  }) => BookingSessionRequest(
    pickupLatitude: 7.8256,
    pickupLongitude: 123.4596,
    pickupName: 'Pagadian Airport',
    dropoffLatitude: 7.8257,
    dropoffLongitude: 123.437,
    dropoffName: 'Downtown',
    distanceKm: 5.3,
    durationMinutes: 12,
    customFareAmount: 3500,
    passengerNote: '',
    fareDiscount: discount,
    passengerCount: passengerCount,
  );

  test('sends a declared discount and keeps it in the saved payload', () {
    final declared = request(discount: FareDiscount.student);

    expect(declared.toJson()['fare_discount'], 'student');
    expect(
      BookingSessionRequest.fromPayload(declared.encodePayload()).fareDiscount,
      FareDiscount.student,
    );
  });

  test('omits the discount when none is declared', () {
    expect(request().toJson().containsKey('fare_discount'), isFalse);
    expect(FareDiscount.fromWire('unknown'), FareDiscount.none);
  });

  test('sends cash as the payment type and keeps it in the saved payload', () {
    final cash = request();

    expect(cash.toJson()['payment_method'], 'cash');
    expect(
      BookingSessionRequest.fromPayload(cash.encodePayload()).paymentMethod,
      PaymentMethod.cash,
    );
    expect(PaymentMethod.fromWire('card'), PaymentMethod.cash);
  });

  test('sends the size of a group and keeps it in the saved payload', () {
    final group = request(passengerCount: 3);

    expect(group.toJson()['passenger_count'], 3);
    expect(
      BookingSessionRequest.fromPayload(group.encodePayload()).passengerCount,
      3,
    );
  });

  test('a request saved before groups existed is for one person', () {
    final single = request();

    expect(single.toJson().containsKey('passenger_count'), isFalse);
    expect(
      BookingSessionRequest.fromPayload(single.encodePayload()).passengerCount,
      1,
    );
  });
}
