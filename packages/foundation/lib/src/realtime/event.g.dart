// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'event.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RealtimeScope _$RealtimeScopeFromJson(Map<String, dynamic> json) =>
    _RealtimeScope(
      rideId: _rideId(json['ride_id']),
      roomId: _roomId(json['room_id']),
      driverId: _driverId(json['driver_id']),
      passengerId: _passengerId(json['passenger_id']),
      driverPool: json['driver_pool'] == null
          ? false
          : _isTrue(json['driver_pool']),
    );

Map<String, dynamic> _$RealtimeScopeToJson(_RealtimeScope instance) =>
    <String, dynamic>{
      'ride_id': ?instance.rideId,
      'room_id': ?instance.roomId,
      'driver_id': ?instance.driverId,
      'passenger_id': ?instance.passengerId,
      'driver_pool': ?_trueOrNull(instance.driverPool),
    };

_RealtimeEnvelope _$RealtimeEnvelopeFromJson(Map<String, dynamic> json) =>
    _RealtimeEnvelope(
      id: _envelopeId(json['id']),
      version: _version(json['version']),
      type: _eventType(json['type']),
      occurredAt: _occurredAt(json['occurred_at']),
      scope: _scope(json['scope']),
      payload: _jsonObject(json['payload']),
    );

Map<String, dynamic> _$RealtimeEnvelopeToJson(_RealtimeEnvelope instance) =>
    <String, dynamic>{
      'id': instance.id,
      'version': instance.version,
      'type': _eventTypeWireValue(instance.type),
      'occurred_at': _utcIso8601(instance.occurredAt),
      'scope': _scopeJson(instance.scope),
      'payload': instance.payload,
    };
