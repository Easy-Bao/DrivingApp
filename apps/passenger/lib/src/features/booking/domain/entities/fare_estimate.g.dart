// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fare_estimate.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_FareEstimate _$FareEstimateFromJson(Map<String, dynamic> json) =>
    _FareEstimate(
      baseFare: _baseFare(json['base_fare']),
      distanceCharge: _distanceCharge(json['distance_charge']),
      timeCharge: _timeCharge(json['time_charge']),
      surgeCharge: _surgeCharge(json['surge_charge']),
      totalFare: _totalFare(json['total_fare']),
      airportSurcharge: json['airport_surcharge'] == null
          ? 0
          : _optionalNumber(json['airport_surcharge']),
      fareDiscount: json['fare_discount'] == null
          ? 0
          : _optionalNumber(json['fare_discount']),
      passengerCount: json['passenger_count'] == null
          ? 1
          : passengerCountOrOne(json['passenger_count']),
    );

Map<String, dynamic> _$FareEstimateToJson(_FareEstimate instance) =>
    <String, dynamic>{
      'base_fare': instance.baseFare,
      'distance_charge': instance.distanceCharge,
      'time_charge': instance.timeCharge,
      'surge_charge': instance.surgeCharge,
      'total_fare': instance.totalFare,
      'airport_surcharge': instance.airportSurcharge,
      'fare_discount': instance.fareDiscount,
      'passenger_count': instance.passengerCount,
    };
