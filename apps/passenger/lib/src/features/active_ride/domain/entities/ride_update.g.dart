// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RideUpdate _$RideUpdateFromJson(Map<String, dynamic> json) => _RideUpdate(
  status: _status(json['status']),
  driverId: _nullableString(_readDriverId(json, 'driverId')),
  driverName: _readDriverName(json, 'driverName') == null
      ? 'Driver'
      : _driverName(_readDriverName(json, 'driverName')),
  vehiclePlate: _readVehiclePlate(json, 'vehiclePlate') == null
      ? '—'
      : _vehiclePlate(_readVehiclePlate(json, 'vehiclePlate')),
  vehicleType: _readVehicleType(json, 'vehicleType') == null
      ? 'Bao Bao'
      : _vehicleType(_readVehicleType(json, 'vehicleType')),
  pickupLat: SafeParse.toNullableDouble(json['pickup_latitude']),
  pickupLng: SafeParse.toNullableDouble(json['pickup_longitude']),
  destinationLat: SafeParse.toNullableDouble(json['dropoff_latitude']),
  destinationLng: SafeParse.toNullableDouble(json['dropoff_longitude']),
);
