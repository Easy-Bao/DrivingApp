import 'package:equatable/equatable.dart';

class const FareEstimate({
  required this.baseFare,
  required this.distanceCharge,
  required this.timeCharge,
  required this.surgeCharge,
  required this.totalFare,
  this.airportSurcharge = 0,
  this.fareDiscount = 0,
}) extends Equatable {
  final double baseFare;
  final double distanceCharge;
  final double timeCharge;
  final double surgeCharge;
  final double totalFare;
  final double airportSurcharge;
  final double fareDiscount;

  factory fromJson(Map<String, dynamic> json) {
    final {
      'base_fare': rawBaseFare,
      'distance_charge': rawDistanceCharge,
      'time_charge': rawTimeCharge,
      'surge_charge': rawSurgeCharge,
      'total_fare': rawTotalFare,
    } = _canonicalPayload(
      json,
    );

    return FareEstimate(
      baseFare: _requiredNumber(rawBaseFare, 'base_fare'),
      distanceCharge: _requiredNumber(rawDistanceCharge, 'distance_charge'),
      timeCharge: _requiredNumber(rawTimeCharge, 'time_charge'),
      surgeCharge: _requiredNumber(rawSurgeCharge, 'surge_charge'),
      totalFare: _requiredNumber(rawTotalFare, 'total_fare'),
      airportSurcharge: _optionalNumber(json['airport_surcharge']),
      fareDiscount: _optionalNumber(json['fare_discount']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'base_fare': baseFare,
      'distance_charge': distanceCharge,
      'time_charge': timeCharge,
      'surge_charge': surgeCharge,
      'total_fare': totalFare,
      'airport_surcharge': airportSurcharge,
      'fare_discount': fareDiscount,
    };
  }

  @override
  List<Object?> get props => [
    baseFare,
    distanceCharge,
    timeCharge,
    surgeCharge,
    totalFare,
    airportSurcharge,
    fareDiscount,
  ];
}

Map<String, Object?> _canonicalPayload(Map<String, dynamic> json) => {
  'base_fare': json['base_fare'],
  'distance_charge': json['distance_charge'],
  'time_charge': json['time_charge'],
  'surge_charge': json['surge_charge'],
  'total_fare': json['total_fare'],
};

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
