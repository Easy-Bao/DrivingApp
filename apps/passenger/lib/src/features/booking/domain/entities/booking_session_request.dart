import 'dart:convert';

import 'package:core_domain/core_domain.dart';
import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_discount.dart';
import 'package:passenger/src/features/booking/domain/entities/payment_method.dart';

part 'booking_session_request.freezed.dart';
part 'booking_session_request.g.dart';

@Freezed(toJson: true)
abstract class BookingSessionRequest with _$BookingSessionRequest {
  @JsonSerializable(createToJson: true)
  const factory BookingSessionRequest({
    @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toDouble)
    required double pickupLatitude,
    @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toDouble)
    required double pickupLongitude,
    @JsonKey(name: 'pickup_name', fromJson: _trimmedText)
    required String pickupName,
    @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toDouble)
    required double dropoffLatitude,
    @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toDouble)
    required double dropoffLongitude,
    @JsonKey(name: 'dropoff_name', fromJson: _trimmedText)
    required String dropoffName,
    @JsonKey(name: 'distance_km', fromJson: SafeParse.toDouble)
    required double distanceKm,
    @JsonKey(name: 'duration_minutes', fromJson: SafeParse.toDouble)
    required double durationMinutes,
    @JsonKey(name: 'custom_fare', fromJson: _fareAmount)
    required int customFareAmount,
    @JsonKey(name: 'passenger_note', fromJson: _text)
    required String passengerNote,
    @Default(FareDiscount.none)
    @JsonKey(
      name: 'fare_discount',
      fromJson: FareDiscount.fromWire,
      toJson: _appliedDiscount,
      includeIfNull: false,
    )
    FareDiscount fareDiscount,
    @Default(1)
    @JsonKey(
      name: 'passenger_count',
      fromJson: passengerCountOrOne,
      toJson: _groupSize,
      includeIfNull: false,
    )
    int passengerCount,
    @Default(PaymentMethod.cash)
    @JsonKey(
      name: 'payment_method',
      fromJson: PaymentMethod.fromWire,
      toJson: _paymentMethod,
    )
    PaymentMethod paymentMethod,
    @JsonKey(
      name: 'target_driver_id',
      fromJson: _optionalRoundedInt,
      includeIfNull: false,
    )
    int? targetDriverId,
    @JsonKey(includeFromJson: false, includeToJson: false)
    String? idempotencyKey,
  }) = _BookingSessionRequest;

  const BookingSessionRequest._();

  factory BookingSessionRequest.fromPayload(String rawPayload) {
    final decoded = jsonDecode(rawPayload);
    if (decoded is! Map) {
      throw const FormatException('The saved ride request is invalid.');
    }
    return BookingSessionRequest.fromJson(Map<String, dynamic>.from(decoded));
  }

  factory BookingSessionRequest.fromJson(Map<String, dynamic> json) =>
      _$BookingSessionRequestFromJson(json);

  String encodePayload() => jsonEncode(toJson());

  RideCoordinates get pickupCoordinates => (pickupLatitude, pickupLongitude);

  RideCoordinates get dropoffCoordinates => (dropoffLatitude, dropoffLongitude);

  DistanceKm get routeDistance => DistanceKm(distanceKm);

  FareCents get customFare => FareCents(customFareAmount);

  bool get isValid =>
      isValidRideCoordinates(pickupCoordinates) &&
      isValidRideCoordinates(dropoffCoordinates) &&
      routeDistance.value.isFinite &&
      routeDistance.value > 0 &&
      durationMinutes.isFinite &&
      durationMinutes > 0 &&
      pickupName.trim().isNotEmpty &&
      dropoffName.trim().isNotEmpty &&
      customFare.isValid;
}

String _text(Object? value) => SafeParse.toStringValue(value);

String _trimmedText(Object? value) => _text(value).trim();

int _fareAmount(Object? value) => _optionalRoundedInt(value) ?? 0;

int? _optionalRoundedInt(Object? value) =>
    SafeParse.toNullableDouble(value)?.round();

String? _appliedDiscount(FareDiscount discount) =>
    discount.applies ? discount.wireValue : null;

int? _groupSize(int passengerCount) =>
    passengerCount > 1 ? passengerCount : null;

String _paymentMethod(PaymentMethod method) => method.wireValue;
