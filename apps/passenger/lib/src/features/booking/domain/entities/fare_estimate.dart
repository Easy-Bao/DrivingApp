import 'package:core_domain/core_domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'fare_estimate.freezed.dart';
part 'fare_estimate.g.dart';

@Freezed(toJson: true)
abstract class FareEstimate with _$FareEstimate {
  @JsonSerializable(createToJson: true)
  const factory FareEstimate({
    @JsonKey(name: 'base_fare', fromJson: _baseFare) required double baseFare,
    @JsonKey(name: 'distance_charge', fromJson: _distanceCharge)
    required double distanceCharge,
    @JsonKey(name: 'time_charge', fromJson: _timeCharge)
    required double timeCharge,
    @JsonKey(name: 'surge_charge', fromJson: _surgeCharge)
    required double surgeCharge,
    @JsonKey(name: 'total_fare', fromJson: _totalFare)
    required double totalFare,
    @Default(0)
    @JsonKey(name: 'airport_surcharge', fromJson: _optionalNumber)
    double airportSurcharge,
    @Default(0)
    @JsonKey(name: 'fare_discount', fromJson: _optionalNumber)
    double fareDiscount,
    @Default(1)
    @JsonKey(name: 'passenger_count', fromJson: passengerCountOrOne)
    int passengerCount,
  }) = _FareEstimate;

  factory FareEstimate.fromJson(Map<String, dynamic> json) =>
      _$FareEstimateFromJson(json);
}

double _baseFare(Object? value) => _requiredNumber(value, 'base_fare');

double _distanceCharge(Object? value) =>
    _requiredNumber(value, 'distance_charge');

double _timeCharge(Object? value) => _requiredNumber(value, 'time_charge');

double _surgeCharge(Object? value) => _requiredNumber(value, 'surge_charge');

double _totalFare(Object? value) => _requiredNumber(value, 'total_fare');

double _optionalNumber(Object? value) {
  return switch (value) {
    final num amount when amount.isFinite && amount > 0 => amount.toDouble(),
    _ => 0,
  };
}

double _requiredNumber(Object? value, String key) {
  return switch (value) {
    final num amount => amount.toDouble(),
    _ => throw FormatException('Missing numeric fare result: $key'),
  };
}
