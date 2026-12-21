import 'package:freezed_annotation/freezed_annotation.dart';

part 'event.freezed.dart';
part 'event.g.dart';

const int realtimeEventVersion = 1;

enum RealtimeEventType {
  rideOfferCreated('ride.offer.created'),
  rideOfferUpdated('ride.offer.updated'),
  rideMatched('ride.matched'),
  rideStatusChanged('ride.status.changed'),
  driverLocationUpdated('driver.location.updated'),
  passengerLocationUpdated('passenger.location.updated'),
  chatMessageCreated('chat.message.created'),
  presenceUpdated('presence.updated');

  const RealtimeEventType(this.wireValue);

  final String wireValue;

  static RealtimeEventType fromWireValue(String value) {
    return RealtimeEventType.values.firstWhere(
      (eventType) => eventType.wireValue == value,
      orElse: () =>
          throw const FormatException('Unsupported realtime event type.'),
    );
  }
}

@Freezed(toJson: true)
abstract class RealtimeScope with _$RealtimeScope {
  @JsonSerializable(createToJson: true, includeIfNull: false)
  const factory RealtimeScope({
    @JsonKey(name: 'ride_id', fromJson: _rideId) String? rideId,
    @JsonKey(name: 'room_id', fromJson: _roomId) String? roomId,
    @JsonKey(name: 'driver_id', fromJson: _driverId) String? driverId,
    @JsonKey(name: 'passenger_id', fromJson: _passengerId) String? passengerId,
    @Default(false)
    @JsonKey(name: 'driver_pool', fromJson: _isTrue, toJson: _trueOrNull)
    bool driverPool,
  }) = _RealtimeScope;

  const RealtimeScope._();

  factory RealtimeScope.fromJson(Map<String, dynamic> json) {
    final scope = _$RealtimeScopeFromJson(json);
    if (scope.isEmpty) {
      throw const FormatException('Realtime event scope is required.');
    }
    return scope;
  }

  bool get isEmpty =>
      _isBlank(rideId) &&
      _isBlank(roomId) &&
      _isBlank(driverId) &&
      _isBlank(passengerId) &&
      !driverPool;
}

@Freezed(toJson: true)
abstract class RealtimeEnvelope with _$RealtimeEnvelope {
  @JsonSerializable(createToJson: true)
  const factory RealtimeEnvelope({
    @JsonKey(fromJson: _envelopeId) required String id,
    @JsonKey(fromJson: _version) required int version,
    @JsonKey(fromJson: _eventType, toJson: _eventTypeWireValue)
    required RealtimeEventType type,
    @JsonKey(name: 'occurred_at', fromJson: _occurredAt, toJson: _utcIso8601)
    required DateTime occurredAt,
    @JsonKey(fromJson: _scope, toJson: _scopeJson) required RealtimeScope scope,
    @JsonKey(fromJson: _jsonObject) required Map<String, dynamic> payload,
  }) = _RealtimeEnvelope;

  const RealtimeEnvelope._();

  factory RealtimeEnvelope.fromJson(Map<String, dynamic> json) {
    if (json['payload'] is! Map || json['scope'] is! Map) {
      throw const FormatException(
        'Realtime event payload and scope must be JSON objects.',
      );
    }
    return _$RealtimeEnvelopeFromJson(json)._validated();
  }

  RealtimeEnvelope _validated() {
    _requiredIdentifier(id, 'id');
    if (version != realtimeEventVersion) {
      throw FormatException('Unsupported realtime event version: $version.');
    }
    if (occurredAt.isUtc == false) {
      throw const FormatException('Realtime event timestamp must be UTC.');
    }
    if (scope.isEmpty) {
      throw const FormatException('Realtime event scope is required.');
    }
    return this;
  }
}

@freezed
sealed class RealtimeEvent with _$RealtimeEvent {
  const factory RealtimeEvent.rideOfferCreated(RealtimeEnvelope envelope) =
      RideOfferCreatedEvent;

  const factory RealtimeEvent.rideOfferUpdated(RealtimeEnvelope envelope) =
      RideOfferUpdatedEvent;

  const factory RealtimeEvent.rideMatched(RealtimeEnvelope envelope) =
      RideMatchedEvent;

  const factory RealtimeEvent.rideStatusChanged(RealtimeEnvelope envelope) =
      RideStatusChangedEvent;

  const factory RealtimeEvent.driverLocationUpdated(RealtimeEnvelope envelope) =
      DriverLocationUpdatedEvent;

  const factory RealtimeEvent.passengerLocationUpdated(
    RealtimeEnvelope envelope,
  ) = PassengerLocationUpdatedEvent;

  const factory RealtimeEvent.chatMessageCreated(RealtimeEnvelope envelope) =
      ChatMessageCreatedEvent;

  const factory RealtimeEvent.presenceUpdated(RealtimeEnvelope envelope) =
      PresenceUpdatedEvent;

  factory RealtimeEvent.fromEnvelope(RealtimeEnvelope envelope) =>
      switch (envelope.type) {
        RealtimeEventType.rideOfferCreated => RideOfferCreatedEvent(envelope),
        RealtimeEventType.rideOfferUpdated => RideOfferUpdatedEvent(envelope),
        RealtimeEventType.rideMatched => RideMatchedEvent(envelope),
        RealtimeEventType.rideStatusChanged => RideStatusChangedEvent(envelope),
        RealtimeEventType.driverLocationUpdated => DriverLocationUpdatedEvent(
          envelope,
        ),
        RealtimeEventType.passengerLocationUpdated =>
          PassengerLocationUpdatedEvent(envelope),
        RealtimeEventType.chatMessageCreated => ChatMessageCreatedEvent(
          envelope,
        ),
        RealtimeEventType.presenceUpdated => PresenceUpdatedEvent(envelope),
      };
}

String? _rideId(Object? value) => _optionalIdentifier(value, 'ride_id');

String? _roomId(Object? value) => _optionalIdentifier(value, 'room_id');

String? _driverId(Object? value) => _optionalIdentifier(value, 'driver_id');

String? _passengerId(Object? value) =>
    _optionalIdentifier(value, 'passenger_id');

bool _isTrue(Object? value) => value == true;

bool? _trueOrNull(bool value) => value ? true : null;

String _envelopeId(Object? value) => _requiredIdentifier(value, 'id');

int _version(Object? value) {
  if (value is! int) {
    throw const FormatException('Realtime event metadata is invalid.');
  }
  return value;
}

RealtimeEventType _eventType(Object? value) =>
    RealtimeEventType.fromWireValue(_requiredIdentifier(value, 'type'));

String _eventTypeWireValue(RealtimeEventType type) => type.wireValue;

DateTime _occurredAt(Object? value) {
  final occurredAt = DateTime.tryParse(value?.toString() ?? '');
  if (occurredAt == null) {
    throw const FormatException('Realtime event metadata is invalid.');
  }
  return occurredAt.toUtc();
}

String _utcIso8601(DateTime value) => value.toUtc().toIso8601String();

RealtimeScope _scope(Object? value) =>
    RealtimeScope.fromJson(Map<String, dynamic>.from(value! as Map));

Map<String, dynamic> _scopeJson(RealtimeScope scope) => scope.toJson();

Map<String, dynamic> _jsonObject(Object? value) =>
    Map<String, dynamic>.from(value! as Map);

String _requiredIdentifier(Object? value, String field) {
  final identifier = _optionalIdentifier(value, field);
  if (identifier == null) {
    throw FormatException('Realtime event $field is required.');
  }
  return identifier;
}

String? _optionalIdentifier(Object? value, String field) {
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Realtime event $field must be a string.');
  }
  if (_isBlank(value) || value.trim() != value || value.length > 128) {
    throw FormatException('Realtime event $field is invalid.');
  }
  return value;
}

bool _isBlank(String? value) => value == null || value.trim().isEmpty;
