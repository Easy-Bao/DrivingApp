// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RealtimeScope {
  @JsonKey(name: 'ride_id', fromJson: _rideId)
  String? get rideId;
  @JsonKey(name: 'room_id', fromJson: _roomId)
  String? get roomId;
  @JsonKey(name: 'driver_id', fromJson: _driverId)
  String? get driverId;
  @JsonKey(name: 'passenger_id', fromJson: _passengerId)
  String? get passengerId;
  @JsonKey(name: 'driver_pool', fromJson: _isTrue, toJson: _trueOrNull)
  bool get driverPool;

  /// Create a copy of RealtimeScope
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RealtimeScopeCopyWith<RealtimeScope> get copyWith =>
      _$RealtimeScopeCopyWithImpl<RealtimeScope>(
        this as RealtimeScope,
        _$identity,
      );

  /// Serializes this RealtimeScope to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as RealtimeScope;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RealtimeScope &&
            (identical(other.rideId, _this.rideId) ||
                other.rideId == _this.rideId) &&
            (identical(other.roomId, _this.roomId) ||
                other.roomId == _this.roomId) &&
            (identical(other.driverId, _this.driverId) ||
                other.driverId == _this.driverId) &&
            (identical(other.passengerId, _this.passengerId) ||
                other.passengerId == _this.passengerId) &&
            (identical(other.driverPool, _this.driverPool) ||
                other.driverPool == _this.driverPool));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as RealtimeScope;
    return Object.hash(
      runtimeType,
      _this.rideId,
      _this.roomId,
      _this.driverId,
      _this.passengerId,
      _this.driverPool,
    );
  }

  @override
  String toString() {
    final _this = this as RealtimeScope;
    return 'RealtimeScope(rideId: ${_this.rideId}, roomId: ${_this.roomId}, driverId: ${_this.driverId}, passengerId: ${_this.passengerId}, driverPool: ${_this.driverPool})';
  }
}

/// @nodoc
abstract mixin class $RealtimeScopeCopyWith<$Res> {
  factory $RealtimeScopeCopyWith(
    RealtimeScope value,
    $Res Function(RealtimeScope) _then,
  ) = _$RealtimeScopeCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(name: 'ride_id', fromJson: _rideId) String? rideId,
    @JsonKey(name: 'room_id', fromJson: _roomId) String? roomId,
    @JsonKey(name: 'driver_id', fromJson: _driverId) String? driverId,
    @JsonKey(name: 'passenger_id', fromJson: _passengerId) String? passengerId,
    @JsonKey(name: 'driver_pool', fromJson: _isTrue, toJson: _trueOrNull)
    bool driverPool,
  });
}

/// @nodoc
class _$RealtimeScopeCopyWithImpl<$Res>
    implements $RealtimeScopeCopyWith<$Res> {
  _$RealtimeScopeCopyWithImpl(this._self, this._then);

  final RealtimeScope _self;
  final $Res Function(RealtimeScope) _then;

  /// Create a copy of RealtimeScope
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? rideId = freezed,
    Object? roomId = freezed,
    Object? driverId = freezed,
    Object? passengerId = freezed,
    Object? driverPool = null,
  }) {
    return _then(
      RealtimeScope(
        rideId: freezed == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as String?,
        roomId: freezed == roomId
            ? _self.roomId
            : roomId // ignore: cast_nullable_to_non_nullable
                  as String?,
        driverId: freezed == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String?,
        passengerId: freezed == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String?,
        driverPool: null == driverPool
            ? _self.driverPool
            : driverPool // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(createToJson: true, includeIfNull: false)
class _RealtimeScope extends RealtimeScope {
  const _RealtimeScope({
    @JsonKey(name: 'ride_id', fromJson: _rideId) this.rideId,
    @JsonKey(name: 'room_id', fromJson: _roomId) this.roomId,
    @JsonKey(name: 'driver_id', fromJson: _driverId) this.driverId,
    @JsonKey(name: 'passenger_id', fromJson: _passengerId) this.passengerId,
    @JsonKey(name: 'driver_pool', fromJson: _isTrue, toJson: _trueOrNull)
    this.driverPool = false,
  }) : super._();

  @override
  @JsonKey(name: 'ride_id', fromJson: _rideId)
  final String? rideId;
  @override
  @JsonKey(name: 'room_id', fromJson: _roomId)
  final String? roomId;
  @override
  @JsonKey(name: 'driver_id', fromJson: _driverId)
  final String? driverId;
  @override
  @JsonKey(name: 'passenger_id', fromJson: _passengerId)
  final String? passengerId;
  @override
  @JsonKey(name: 'driver_pool', fromJson: _isTrue, toJson: _trueOrNull)
  final bool driverPool;

  /// Create a copy of RealtimeScope
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RealtimeScopeCopyWith<_RealtimeScope> get copyWith =>
      __$RealtimeScopeCopyWithImpl<_RealtimeScope>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$RealtimeScopeToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RealtimeScope &&
            (identical(other.rideId, rideId) || other.rideId == rideId) &&
            (identical(other.roomId, roomId) || other.roomId == roomId) &&
            (identical(other.driverId, driverId) ||
                other.driverId == driverId) &&
            (identical(other.passengerId, passengerId) ||
                other.passengerId == passengerId) &&
            (identical(other.driverPool, driverPool) ||
                other.driverPool == driverPool));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      rideId,
      roomId,
      driverId,
      passengerId,
      driverPool,
    );
  }

  @override
  String toString() {
    return 'RealtimeScope(rideId: $rideId, roomId: $roomId, driverId: $driverId, passengerId: $passengerId, driverPool: $driverPool)';
  }
}

/// @nodoc
abstract mixin class _$RealtimeScopeCopyWith<$Res>
    implements $RealtimeScopeCopyWith<$Res> {
  factory _$RealtimeScopeCopyWith(
    _RealtimeScope value,
    $Res Function(_RealtimeScope) _then,
  ) = __$RealtimeScopeCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(name: 'ride_id', fromJson: _rideId) String? rideId,
    @JsonKey(name: 'room_id', fromJson: _roomId) String? roomId,
    @JsonKey(name: 'driver_id', fromJson: _driverId) String? driverId,
    @JsonKey(name: 'passenger_id', fromJson: _passengerId) String? passengerId,
    @JsonKey(name: 'driver_pool', fromJson: _isTrue, toJson: _trueOrNull)
    bool driverPool,
  });
}

/// @nodoc
class __$RealtimeScopeCopyWithImpl<$Res>
    implements _$RealtimeScopeCopyWith<$Res> {
  __$RealtimeScopeCopyWithImpl(this._self, this._then);

  final _RealtimeScope _self;
  final $Res Function(_RealtimeScope) _then;

  /// Create a copy of RealtimeScope
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? rideId = freezed,
    Object? roomId = freezed,
    Object? driverId = freezed,
    Object? passengerId = freezed,
    Object? driverPool = null,
  }) {
    return _then(
      _RealtimeScope(
        rideId: freezed == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as String?,
        roomId: freezed == roomId
            ? _self.roomId
            : roomId // ignore: cast_nullable_to_non_nullable
                  as String?,
        driverId: freezed == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String?,
        passengerId: freezed == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String?,
        driverPool: null == driverPool
            ? _self.driverPool
            : driverPool // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
mixin _$RealtimeEnvelope {
  @JsonKey(fromJson: _envelopeId)
  String get id;
  @JsonKey(fromJson: _version)
  int get version;
  @JsonKey(fromJson: _eventType, toJson: _eventTypeWireValue)
  RealtimeEventType get type;
  @JsonKey(name: 'occurred_at', fromJson: _occurredAt, toJson: _utcIso8601)
  DateTime get occurredAt;
  @JsonKey(fromJson: _scope, toJson: _scopeJson)
  RealtimeScope get scope;
  @JsonKey(fromJson: _jsonObject)
  Map<String, dynamic> get payload;

  /// Create a copy of RealtimeEnvelope
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RealtimeEnvelopeCopyWith<RealtimeEnvelope> get copyWith =>
      _$RealtimeEnvelopeCopyWithImpl<RealtimeEnvelope>(
        this as RealtimeEnvelope,
        _$identity,
      );

  /// Serializes this RealtimeEnvelope to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as RealtimeEnvelope;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RealtimeEnvelope &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.version, _this.version) ||
                other.version == _this.version) &&
            (identical(other.type, _this.type) || other.type == _this.type) &&
            (identical(other.occurredAt, _this.occurredAt) ||
                other.occurredAt == _this.occurredAt) &&
            (identical(other.scope, _this.scope) ||
                other.scope == _this.scope) &&
            const DeepCollectionEquality().equals(
              other.payload,
              _this.payload,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as RealtimeEnvelope;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.version,
      _this.type,
      _this.occurredAt,
      _this.scope,
      const DeepCollectionEquality().hash(_this.payload),
    );
  }

  @override
  String toString() {
    final _this = this as RealtimeEnvelope;
    return 'RealtimeEnvelope(id: ${_this.id}, version: ${_this.version}, type: ${_this.type}, occurredAt: ${_this.occurredAt}, scope: ${_this.scope}, payload: ${_this.payload})';
  }
}

/// @nodoc
abstract mixin class $RealtimeEnvelopeCopyWith<$Res> {
  factory $RealtimeEnvelopeCopyWith(
    RealtimeEnvelope value,
    $Res Function(RealtimeEnvelope) _then,
  ) = _$RealtimeEnvelopeCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(fromJson: _envelopeId) String id,
    @JsonKey(fromJson: _version) int version,
    @JsonKey(fromJson: _eventType, toJson: _eventTypeWireValue)
    RealtimeEventType type,
    @JsonKey(name: 'occurred_at', fromJson: _occurredAt, toJson: _utcIso8601)
    DateTime occurredAt,
    @JsonKey(fromJson: _scope, toJson: _scopeJson) RealtimeScope scope,
    @JsonKey(fromJson: _jsonObject) Map<String, dynamic> payload,
  });

  $RealtimeScopeCopyWith<$Res> get scope;
}

/// @nodoc
class _$RealtimeEnvelopeCopyWithImpl<$Res>
    implements $RealtimeEnvelopeCopyWith<$Res> {
  _$RealtimeEnvelopeCopyWithImpl(this._self, this._then);

  final RealtimeEnvelope _self;
  final $Res Function(RealtimeEnvelope) _then;

  /// Create a copy of RealtimeEnvelope
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? version = null,
    Object? type = null,
    Object? occurredAt = null,
    Object? scope = null,
    Object? payload = null,
  }) {
    return _then(
      RealtimeEnvelope(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        version: null == version
            ? _self.version
            : version // ignore: cast_nullable_to_non_nullable
                  as int,
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as RealtimeEventType,
        occurredAt: null == occurredAt
            ? _self.occurredAt
            : occurredAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        scope: null == scope
            ? _self.scope
            : scope // ignore: cast_nullable_to_non_nullable
                  as RealtimeScope,
        payload: null == payload
            ? _self.payload
            : payload // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>,
      ),
    );
  }

  /// Create a copy of RealtimeEnvelope
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RealtimeScopeCopyWith<$Res> get scope {
    return $RealtimeScopeCopyWith<$Res>(_self.scope, (value) {
      return _then(_self.copyWith(scope: value));
    });
  }
}

/// @nodoc

@JsonSerializable(createToJson: true)
class _RealtimeEnvelope extends RealtimeEnvelope {
  const _RealtimeEnvelope({
    @JsonKey(fromJson: _envelopeId) required this.id,
    @JsonKey(fromJson: _version) required this.version,
    @JsonKey(fromJson: _eventType, toJson: _eventTypeWireValue)
    required this.type,
    @JsonKey(name: 'occurred_at', fromJson: _occurredAt, toJson: _utcIso8601)
    required this.occurredAt,
    @JsonKey(fromJson: _scope, toJson: _scopeJson) required this.scope,
    @JsonKey(fromJson: _jsonObject) required Map<String, dynamic> payload,
  }) : _payload = payload,
       super._();

  @override
  @JsonKey(fromJson: _envelopeId)
  final String id;
  @override
  @JsonKey(fromJson: _version)
  final int version;
  @override
  @JsonKey(fromJson: _eventType, toJson: _eventTypeWireValue)
  final RealtimeEventType type;
  @override
  @JsonKey(name: 'occurred_at', fromJson: _occurredAt, toJson: _utcIso8601)
  final DateTime occurredAt;
  @override
  @JsonKey(fromJson: _scope, toJson: _scopeJson)
  final RealtimeScope scope;
  final Map<String, dynamic> _payload;
  @override
  @JsonKey(fromJson: _jsonObject)
  Map<String, dynamic> get payload {
    if (_payload is EqualUnmodifiableMapView) return _payload;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_payload);
  }

  /// Create a copy of RealtimeEnvelope
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RealtimeEnvelopeCopyWith<_RealtimeEnvelope> get copyWith =>
      __$RealtimeEnvelopeCopyWithImpl<_RealtimeEnvelope>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$RealtimeEnvelopeToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RealtimeEnvelope &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.version, version) || other.version == version) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.occurredAt, occurredAt) ||
                other.occurredAt == occurredAt) &&
            (identical(other.scope, scope) || other.scope == scope) &&
            const DeepCollectionEquality().equals(other.payload, _payload));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      version,
      type,
      occurredAt,
      scope,
      const DeepCollectionEquality().hash(_payload),
    );
  }

  @override
  String toString() {
    return 'RealtimeEnvelope(id: $id, version: $version, type: $type, occurredAt: $occurredAt, scope: $scope, payload: $payload)';
  }
}

/// @nodoc
abstract mixin class _$RealtimeEnvelopeCopyWith<$Res>
    implements $RealtimeEnvelopeCopyWith<$Res> {
  factory _$RealtimeEnvelopeCopyWith(
    _RealtimeEnvelope value,
    $Res Function(_RealtimeEnvelope) _then,
  ) = __$RealtimeEnvelopeCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(fromJson: _envelopeId) String id,
    @JsonKey(fromJson: _version) int version,
    @JsonKey(fromJson: _eventType, toJson: _eventTypeWireValue)
    RealtimeEventType type,
    @JsonKey(name: 'occurred_at', fromJson: _occurredAt, toJson: _utcIso8601)
    DateTime occurredAt,
    @JsonKey(fromJson: _scope, toJson: _scopeJson) RealtimeScope scope,
    @JsonKey(fromJson: _jsonObject) Map<String, dynamic> payload,
  });

  @override
  $RealtimeScopeCopyWith<$Res> get scope;
}

/// @nodoc
class __$RealtimeEnvelopeCopyWithImpl<$Res>
    implements _$RealtimeEnvelopeCopyWith<$Res> {
  __$RealtimeEnvelopeCopyWithImpl(this._self, this._then);

  final _RealtimeEnvelope _self;
  final $Res Function(_RealtimeEnvelope) _then;

  /// Create a copy of RealtimeEnvelope
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? version = null,
    Object? type = null,
    Object? occurredAt = null,
    Object? scope = null,
    Object? payload = null,
  }) {
    return _then(
      _RealtimeEnvelope(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        version: null == version
            ? _self.version
            : version // ignore: cast_nullable_to_non_nullable
                  as int,
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as RealtimeEventType,
        occurredAt: null == occurredAt
            ? _self.occurredAt
            : occurredAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        scope: null == scope
            ? _self.scope
            : scope // ignore: cast_nullable_to_non_nullable
                  as RealtimeScope,
        payload: null == payload
            ? _self._payload
            : payload // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>,
      ),
    );
  }

  /// Create a copy of RealtimeEnvelope
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RealtimeScopeCopyWith<$Res> get scope {
    return $RealtimeScopeCopyWith<$Res>(_self.scope, (value) {
      return _then(_self.copyWith(scope: value));
    });
  }
}

/// @nodoc
mixin _$RealtimeEvent {
  RealtimeEnvelope get envelope;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RealtimeEventCopyWith<RealtimeEvent> get copyWith =>
      _$RealtimeEventCopyWithImpl<RealtimeEvent>(
        this as RealtimeEvent,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as RealtimeEvent;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RealtimeEvent &&
            (identical(other.envelope, _this.envelope) ||
                other.envelope == _this.envelope));
  }

  @override
  int get hashCode {
    final _this = this as RealtimeEvent;
    return Object.hash(runtimeType, _this.envelope);
  }

  @override
  String toString() {
    final _this = this as RealtimeEvent;
    return 'RealtimeEvent(envelope: ${_this.envelope})';
  }
}

/// @nodoc
abstract mixin class $RealtimeEventCopyWith<$Res> {
  factory $RealtimeEventCopyWith(
    RealtimeEvent value,
    $Res Function(RealtimeEvent) _then,
  ) = _$RealtimeEventCopyWithImpl;
  @useResult
  $Res call({RealtimeEnvelope envelope});

  $RealtimeEnvelopeCopyWith<$Res> get envelope;
}

/// @nodoc
class _$RealtimeEventCopyWithImpl<$Res>
    implements $RealtimeEventCopyWith<$Res> {
  _$RealtimeEventCopyWithImpl(this._self, this._then);

  final RealtimeEvent _self;
  final $Res Function(RealtimeEvent) _then;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? envelope = null}) {
    return _then(
      _self.copyWith(
        envelope: null == envelope
            ? _self.envelope
            : envelope // ignore: cast_nullable_to_non_nullable
                  as RealtimeEnvelope,
      ),
    );
  }

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RealtimeEnvelopeCopyWith<$Res> get envelope {
    return $RealtimeEnvelopeCopyWith<$Res>(_self.envelope, (value) {
      return _then(_self.copyWith(envelope: value));
    });
  }
}

/// @nodoc

class RideOfferCreatedEvent implements RealtimeEvent {
  const RideOfferCreatedEvent(this.envelope);

  @override
  final RealtimeEnvelope envelope;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideOfferCreatedEventCopyWith<RideOfferCreatedEvent> get copyWith =>
      _$RideOfferCreatedEventCopyWithImpl<RideOfferCreatedEvent>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideOfferCreatedEvent &&
            (identical(other.envelope, envelope) ||
                other.envelope == envelope));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, envelope);
  }

  @override
  String toString() {
    return 'RealtimeEvent.rideOfferCreated(envelope: $envelope)';
  }
}

/// @nodoc
abstract mixin class $RideOfferCreatedEventCopyWith<$Res>
    implements $RealtimeEventCopyWith<$Res> {
  factory $RideOfferCreatedEventCopyWith(
    RideOfferCreatedEvent value,
    $Res Function(RideOfferCreatedEvent) _then,
  ) = _$RideOfferCreatedEventCopyWithImpl;
  @override
  @useResult
  $Res call({RealtimeEnvelope envelope});

  @override
  $RealtimeEnvelopeCopyWith<$Res> get envelope;
}

/// @nodoc
class _$RideOfferCreatedEventCopyWithImpl<$Res>
    implements $RideOfferCreatedEventCopyWith<$Res> {
  _$RideOfferCreatedEventCopyWithImpl(this._self, this._then);

  final RideOfferCreatedEvent _self;
  final $Res Function(RideOfferCreatedEvent) _then;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? envelope = null}) {
    return _then(
      RideOfferCreatedEvent(
        null == envelope
            ? _self.envelope
            : envelope // ignore: cast_nullable_to_non_nullable
                  as RealtimeEnvelope,
      ),
    );
  }

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RealtimeEnvelopeCopyWith<$Res> get envelope {
    return $RealtimeEnvelopeCopyWith<$Res>(_self.envelope, (value) {
      return _then(_self.copyWith(envelope: value));
    });
  }
}

/// @nodoc

class RideOfferUpdatedEvent implements RealtimeEvent {
  const RideOfferUpdatedEvent(this.envelope);

  @override
  final RealtimeEnvelope envelope;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideOfferUpdatedEventCopyWith<RideOfferUpdatedEvent> get copyWith =>
      _$RideOfferUpdatedEventCopyWithImpl<RideOfferUpdatedEvent>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideOfferUpdatedEvent &&
            (identical(other.envelope, envelope) ||
                other.envelope == envelope));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, envelope);
  }

  @override
  String toString() {
    return 'RealtimeEvent.rideOfferUpdated(envelope: $envelope)';
  }
}

/// @nodoc
abstract mixin class $RideOfferUpdatedEventCopyWith<$Res>
    implements $RealtimeEventCopyWith<$Res> {
  factory $RideOfferUpdatedEventCopyWith(
    RideOfferUpdatedEvent value,
    $Res Function(RideOfferUpdatedEvent) _then,
  ) = _$RideOfferUpdatedEventCopyWithImpl;
  @override
  @useResult
  $Res call({RealtimeEnvelope envelope});

  @override
  $RealtimeEnvelopeCopyWith<$Res> get envelope;
}

/// @nodoc
class _$RideOfferUpdatedEventCopyWithImpl<$Res>
    implements $RideOfferUpdatedEventCopyWith<$Res> {
  _$RideOfferUpdatedEventCopyWithImpl(this._self, this._then);

  final RideOfferUpdatedEvent _self;
  final $Res Function(RideOfferUpdatedEvent) _then;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? envelope = null}) {
    return _then(
      RideOfferUpdatedEvent(
        null == envelope
            ? _self.envelope
            : envelope // ignore: cast_nullable_to_non_nullable
                  as RealtimeEnvelope,
      ),
    );
  }

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RealtimeEnvelopeCopyWith<$Res> get envelope {
    return $RealtimeEnvelopeCopyWith<$Res>(_self.envelope, (value) {
      return _then(_self.copyWith(envelope: value));
    });
  }
}

/// @nodoc

class RideMatchedEvent implements RealtimeEvent {
  const RideMatchedEvent(this.envelope);

  @override
  final RealtimeEnvelope envelope;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideMatchedEventCopyWith<RideMatchedEvent> get copyWith =>
      _$RideMatchedEventCopyWithImpl<RideMatchedEvent>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideMatchedEvent &&
            (identical(other.envelope, envelope) ||
                other.envelope == envelope));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, envelope);
  }

  @override
  String toString() {
    return 'RealtimeEvent.rideMatched(envelope: $envelope)';
  }
}

/// @nodoc
abstract mixin class $RideMatchedEventCopyWith<$Res>
    implements $RealtimeEventCopyWith<$Res> {
  factory $RideMatchedEventCopyWith(
    RideMatchedEvent value,
    $Res Function(RideMatchedEvent) _then,
  ) = _$RideMatchedEventCopyWithImpl;
  @override
  @useResult
  $Res call({RealtimeEnvelope envelope});

  @override
  $RealtimeEnvelopeCopyWith<$Res> get envelope;
}

/// @nodoc
class _$RideMatchedEventCopyWithImpl<$Res>
    implements $RideMatchedEventCopyWith<$Res> {
  _$RideMatchedEventCopyWithImpl(this._self, this._then);

  final RideMatchedEvent _self;
  final $Res Function(RideMatchedEvent) _then;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? envelope = null}) {
    return _then(
      RideMatchedEvent(
        null == envelope
            ? _self.envelope
            : envelope // ignore: cast_nullable_to_non_nullable
                  as RealtimeEnvelope,
      ),
    );
  }

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RealtimeEnvelopeCopyWith<$Res> get envelope {
    return $RealtimeEnvelopeCopyWith<$Res>(_self.envelope, (value) {
      return _then(_self.copyWith(envelope: value));
    });
  }
}

/// @nodoc

class RideStatusChangedEvent implements RealtimeEvent {
  const RideStatusChangedEvent(this.envelope);

  @override
  final RealtimeEnvelope envelope;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideStatusChangedEventCopyWith<RideStatusChangedEvent> get copyWith =>
      _$RideStatusChangedEventCopyWithImpl<RideStatusChangedEvent>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideStatusChangedEvent &&
            (identical(other.envelope, envelope) ||
                other.envelope == envelope));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, envelope);
  }

  @override
  String toString() {
    return 'RealtimeEvent.rideStatusChanged(envelope: $envelope)';
  }
}

/// @nodoc
abstract mixin class $RideStatusChangedEventCopyWith<$Res>
    implements $RealtimeEventCopyWith<$Res> {
  factory $RideStatusChangedEventCopyWith(
    RideStatusChangedEvent value,
    $Res Function(RideStatusChangedEvent) _then,
  ) = _$RideStatusChangedEventCopyWithImpl;
  @override
  @useResult
  $Res call({RealtimeEnvelope envelope});

  @override
  $RealtimeEnvelopeCopyWith<$Res> get envelope;
}

/// @nodoc
class _$RideStatusChangedEventCopyWithImpl<$Res>
    implements $RideStatusChangedEventCopyWith<$Res> {
  _$RideStatusChangedEventCopyWithImpl(this._self, this._then);

  final RideStatusChangedEvent _self;
  final $Res Function(RideStatusChangedEvent) _then;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? envelope = null}) {
    return _then(
      RideStatusChangedEvent(
        null == envelope
            ? _self.envelope
            : envelope // ignore: cast_nullable_to_non_nullable
                  as RealtimeEnvelope,
      ),
    );
  }

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RealtimeEnvelopeCopyWith<$Res> get envelope {
    return $RealtimeEnvelopeCopyWith<$Res>(_self.envelope, (value) {
      return _then(_self.copyWith(envelope: value));
    });
  }
}

/// @nodoc

class DriverLocationUpdatedEvent implements RealtimeEvent {
  const DriverLocationUpdatedEvent(this.envelope);

  @override
  final RealtimeEnvelope envelope;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DriverLocationUpdatedEventCopyWith<DriverLocationUpdatedEvent>
  get copyWith =>
      _$DriverLocationUpdatedEventCopyWithImpl<DriverLocationUpdatedEvent>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DriverLocationUpdatedEvent &&
            (identical(other.envelope, envelope) ||
                other.envelope == envelope));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, envelope);
  }

  @override
  String toString() {
    return 'RealtimeEvent.driverLocationUpdated(envelope: $envelope)';
  }
}

/// @nodoc
abstract mixin class $DriverLocationUpdatedEventCopyWith<$Res>
    implements $RealtimeEventCopyWith<$Res> {
  factory $DriverLocationUpdatedEventCopyWith(
    DriverLocationUpdatedEvent value,
    $Res Function(DriverLocationUpdatedEvent) _then,
  ) = _$DriverLocationUpdatedEventCopyWithImpl;
  @override
  @useResult
  $Res call({RealtimeEnvelope envelope});

  @override
  $RealtimeEnvelopeCopyWith<$Res> get envelope;
}

/// @nodoc
class _$DriverLocationUpdatedEventCopyWithImpl<$Res>
    implements $DriverLocationUpdatedEventCopyWith<$Res> {
  _$DriverLocationUpdatedEventCopyWithImpl(this._self, this._then);

  final DriverLocationUpdatedEvent _self;
  final $Res Function(DriverLocationUpdatedEvent) _then;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? envelope = null}) {
    return _then(
      DriverLocationUpdatedEvent(
        null == envelope
            ? _self.envelope
            : envelope // ignore: cast_nullable_to_non_nullable
                  as RealtimeEnvelope,
      ),
    );
  }

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RealtimeEnvelopeCopyWith<$Res> get envelope {
    return $RealtimeEnvelopeCopyWith<$Res>(_self.envelope, (value) {
      return _then(_self.copyWith(envelope: value));
    });
  }
}

/// @nodoc

class PassengerLocationUpdatedEvent implements RealtimeEvent {
  const PassengerLocationUpdatedEvent(this.envelope);

  @override
  final RealtimeEnvelope envelope;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PassengerLocationUpdatedEventCopyWith<PassengerLocationUpdatedEvent>
  get copyWith =>
      _$PassengerLocationUpdatedEventCopyWithImpl<
        PassengerLocationUpdatedEvent
      >(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PassengerLocationUpdatedEvent &&
            (identical(other.envelope, envelope) ||
                other.envelope == envelope));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, envelope);
  }

  @override
  String toString() {
    return 'RealtimeEvent.passengerLocationUpdated(envelope: $envelope)';
  }
}

/// @nodoc
abstract mixin class $PassengerLocationUpdatedEventCopyWith<$Res>
    implements $RealtimeEventCopyWith<$Res> {
  factory $PassengerLocationUpdatedEventCopyWith(
    PassengerLocationUpdatedEvent value,
    $Res Function(PassengerLocationUpdatedEvent) _then,
  ) = _$PassengerLocationUpdatedEventCopyWithImpl;
  @override
  @useResult
  $Res call({RealtimeEnvelope envelope});

  @override
  $RealtimeEnvelopeCopyWith<$Res> get envelope;
}

/// @nodoc
class _$PassengerLocationUpdatedEventCopyWithImpl<$Res>
    implements $PassengerLocationUpdatedEventCopyWith<$Res> {
  _$PassengerLocationUpdatedEventCopyWithImpl(this._self, this._then);

  final PassengerLocationUpdatedEvent _self;
  final $Res Function(PassengerLocationUpdatedEvent) _then;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? envelope = null}) {
    return _then(
      PassengerLocationUpdatedEvent(
        null == envelope
            ? _self.envelope
            : envelope // ignore: cast_nullable_to_non_nullable
                  as RealtimeEnvelope,
      ),
    );
  }

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RealtimeEnvelopeCopyWith<$Res> get envelope {
    return $RealtimeEnvelopeCopyWith<$Res>(_self.envelope, (value) {
      return _then(_self.copyWith(envelope: value));
    });
  }
}

/// @nodoc

class ChatMessageCreatedEvent implements RealtimeEvent {
  const ChatMessageCreatedEvent(this.envelope);

  @override
  final RealtimeEnvelope envelope;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ChatMessageCreatedEventCopyWith<ChatMessageCreatedEvent> get copyWith =>
      _$ChatMessageCreatedEventCopyWithImpl<ChatMessageCreatedEvent>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ChatMessageCreatedEvent &&
            (identical(other.envelope, envelope) ||
                other.envelope == envelope));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, envelope);
  }

  @override
  String toString() {
    return 'RealtimeEvent.chatMessageCreated(envelope: $envelope)';
  }
}

/// @nodoc
abstract mixin class $ChatMessageCreatedEventCopyWith<$Res>
    implements $RealtimeEventCopyWith<$Res> {
  factory $ChatMessageCreatedEventCopyWith(
    ChatMessageCreatedEvent value,
    $Res Function(ChatMessageCreatedEvent) _then,
  ) = _$ChatMessageCreatedEventCopyWithImpl;
  @override
  @useResult
  $Res call({RealtimeEnvelope envelope});

  @override
  $RealtimeEnvelopeCopyWith<$Res> get envelope;
}

/// @nodoc
class _$ChatMessageCreatedEventCopyWithImpl<$Res>
    implements $ChatMessageCreatedEventCopyWith<$Res> {
  _$ChatMessageCreatedEventCopyWithImpl(this._self, this._then);

  final ChatMessageCreatedEvent _self;
  final $Res Function(ChatMessageCreatedEvent) _then;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? envelope = null}) {
    return _then(
      ChatMessageCreatedEvent(
        null == envelope
            ? _self.envelope
            : envelope // ignore: cast_nullable_to_non_nullable
                  as RealtimeEnvelope,
      ),
    );
  }

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RealtimeEnvelopeCopyWith<$Res> get envelope {
    return $RealtimeEnvelopeCopyWith<$Res>(_self.envelope, (value) {
      return _then(_self.copyWith(envelope: value));
    });
  }
}

/// @nodoc

class PresenceUpdatedEvent implements RealtimeEvent {
  const PresenceUpdatedEvent(this.envelope);

  @override
  final RealtimeEnvelope envelope;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PresenceUpdatedEventCopyWith<PresenceUpdatedEvent> get copyWith =>
      _$PresenceUpdatedEventCopyWithImpl<PresenceUpdatedEvent>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PresenceUpdatedEvent &&
            (identical(other.envelope, envelope) ||
                other.envelope == envelope));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, envelope);
  }

  @override
  String toString() {
    return 'RealtimeEvent.presenceUpdated(envelope: $envelope)';
  }
}

/// @nodoc
abstract mixin class $PresenceUpdatedEventCopyWith<$Res>
    implements $RealtimeEventCopyWith<$Res> {
  factory $PresenceUpdatedEventCopyWith(
    PresenceUpdatedEvent value,
    $Res Function(PresenceUpdatedEvent) _then,
  ) = _$PresenceUpdatedEventCopyWithImpl;
  @override
  @useResult
  $Res call({RealtimeEnvelope envelope});

  @override
  $RealtimeEnvelopeCopyWith<$Res> get envelope;
}

/// @nodoc
class _$PresenceUpdatedEventCopyWithImpl<$Res>
    implements $PresenceUpdatedEventCopyWith<$Res> {
  _$PresenceUpdatedEventCopyWithImpl(this._self, this._then);

  final PresenceUpdatedEvent _self;
  final $Res Function(PresenceUpdatedEvent) _then;

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? envelope = null}) {
    return _then(
      PresenceUpdatedEvent(
        null == envelope
            ? _self.envelope
            : envelope // ignore: cast_nullable_to_non_nullable
                  as RealtimeEnvelope,
      ),
    );
  }

  /// Create a copy of RealtimeEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RealtimeEnvelopeCopyWith<$Res> get envelope {
    return $RealtimeEnvelopeCopyWith<$Res>(_self.envelope, (value) {
      return _then(_self.copyWith(envelope: value));
    });
  }
}
