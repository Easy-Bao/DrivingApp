// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booking_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ShortHopBookingState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is ShortHopBookingState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ShortHopBookingState()';
  }
}

/// @nodoc
class $ShortHopBookingStateCopyWith<$Res> {
  $ShortHopBookingStateCopyWith(
    ShortHopBookingState _,
    $Res Function(ShortHopBookingState) __,
  );
}

/// @nodoc

class ShortHopIdle implements ShortHopBookingState {
  const ShortHopIdle();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is ShortHopIdle);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ShortHopBookingState.idle()';
  }
}

/// @nodoc

class ShortHopDispatching implements ShortHopBookingState {
  const ShortHopDispatching({
    required this.sessionId,
    required this.pickup,
    required this.destination,
    required this.routeDistance,
    required this.estimatedFare,
  });

  final BookingSessionId sessionId;
  final RideCoordinates pickup;
  final RideCoordinates destination;
  final DistanceKm routeDistance;
  final FareCents estimatedFare;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ShortHopDispatchingCopyWith<ShortHopDispatching> get copyWith =>
      _$ShortHopDispatchingCopyWithImpl<ShortHopDispatching>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ShortHopDispatching &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.pickup, pickup) || other.pickup == pickup) &&
            (identical(other.destination, destination) ||
                other.destination == destination) &&
            (identical(other.routeDistance, routeDistance) ||
                other.routeDistance == routeDistance) &&
            (identical(other.estimatedFare, estimatedFare) ||
                other.estimatedFare == estimatedFare));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      sessionId,
      pickup,
      destination,
      routeDistance,
      estimatedFare,
    );
  }

  @override
  String toString() {
    return 'ShortHopBookingState.dispatching(sessionId: $sessionId, pickup: $pickup, destination: $destination, routeDistance: $routeDistance, estimatedFare: $estimatedFare)';
  }
}

/// @nodoc
abstract mixin class $ShortHopDispatchingCopyWith<$Res>
    implements $ShortHopBookingStateCopyWith<$Res> {
  factory $ShortHopDispatchingCopyWith(
    ShortHopDispatching value,
    $Res Function(ShortHopDispatching) _then,
  ) = _$ShortHopDispatchingCopyWithImpl;
  @useResult
  $Res call({
    BookingSessionId sessionId,
    RideCoordinates pickup,
    RideCoordinates destination,
    DistanceKm routeDistance,
    FareCents estimatedFare,
  });
}

/// @nodoc
class _$ShortHopDispatchingCopyWithImpl<$Res>
    implements $ShortHopDispatchingCopyWith<$Res> {
  _$ShortHopDispatchingCopyWithImpl(this._self, this._then);

  final ShortHopDispatching _self;
  final $Res Function(ShortHopDispatching) _then;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? sessionId = null,
    Object? pickup = null,
    Object? destination = null,
    Object? routeDistance = null,
    Object? estimatedFare = null,
  }) {
    return _then(
      ShortHopDispatching(
        sessionId: null == sessionId
            ? _self.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as BookingSessionId,
        pickup: null == pickup
            ? _self.pickup
            : pickup // ignore: cast_nullable_to_non_nullable
                  as RideCoordinates,
        destination: null == destination
            ? _self.destination
            : destination // ignore: cast_nullable_to_non_nullable
                  as RideCoordinates,
        routeDistance: null == routeDistance
            ? _self.routeDistance
            : routeDistance // ignore: cast_nullable_to_non_nullable
                  as DistanceKm,
        estimatedFare: null == estimatedFare
            ? _self.estimatedFare
            : estimatedFare // ignore: cast_nullable_to_non_nullable
                  as FareCents,
      ),
    );
  }
}

/// @nodoc

class ShortHopDriverAssigned implements ShortHopBookingState {
  const ShortHopDriverAssigned({
    required this.rideId,
    required this.driver,
    required this.driverLocation,
    required this.pickup,
    required this.destination,
    required this.eta,
  });

  final RideId rideId;
  final RideDriver driver;
  final RideCoordinates driverLocation;
  final RideCoordinates pickup;
  final RideCoordinates destination;
  final Duration eta;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ShortHopDriverAssignedCopyWith<ShortHopDriverAssigned> get copyWith =>
      _$ShortHopDriverAssignedCopyWithImpl<ShortHopDriverAssigned>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ShortHopDriverAssigned &&
            (identical(other.rideId, rideId) || other.rideId == rideId) &&
            (identical(other.driver, driver) || other.driver == driver) &&
            (identical(other.driverLocation, driverLocation) ||
                other.driverLocation == driverLocation) &&
            (identical(other.pickup, pickup) || other.pickup == pickup) &&
            (identical(other.destination, destination) ||
                other.destination == destination) &&
            (identical(other.eta, eta) || other.eta == eta));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      rideId,
      driver,
      driverLocation,
      pickup,
      destination,
      eta,
    );
  }

  @override
  String toString() {
    return 'ShortHopBookingState.driverAssigned(rideId: $rideId, driver: $driver, driverLocation: $driverLocation, pickup: $pickup, destination: $destination, eta: $eta)';
  }
}

/// @nodoc
abstract mixin class $ShortHopDriverAssignedCopyWith<$Res>
    implements $ShortHopBookingStateCopyWith<$Res> {
  factory $ShortHopDriverAssignedCopyWith(
    ShortHopDriverAssigned value,
    $Res Function(ShortHopDriverAssigned) _then,
  ) = _$ShortHopDriverAssignedCopyWithImpl;
  @useResult
  $Res call({
    RideId rideId,
    RideDriver driver,
    RideCoordinates driverLocation,
    RideCoordinates pickup,
    RideCoordinates destination,
    Duration eta,
  });

  $RideDriverCopyWith<$Res> get driver;
}

/// @nodoc
class _$ShortHopDriverAssignedCopyWithImpl<$Res>
    implements $ShortHopDriverAssignedCopyWith<$Res> {
  _$ShortHopDriverAssignedCopyWithImpl(this._self, this._then);

  final ShortHopDriverAssigned _self;
  final $Res Function(ShortHopDriverAssigned) _then;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? rideId = null,
    Object? driver = null,
    Object? driverLocation = null,
    Object? pickup = null,
    Object? destination = null,
    Object? eta = null,
  }) {
    return _then(
      ShortHopDriverAssigned(
        rideId: null == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as RideId,
        driver: null == driver
            ? _self.driver
            : driver // ignore: cast_nullable_to_non_nullable
                  as RideDriver,
        driverLocation: null == driverLocation
            ? _self.driverLocation
            : driverLocation // ignore: cast_nullable_to_non_nullable
                  as RideCoordinates,
        pickup: null == pickup
            ? _self.pickup
            : pickup // ignore: cast_nullable_to_non_nullable
                  as RideCoordinates,
        destination: null == destination
            ? _self.destination
            : destination // ignore: cast_nullable_to_non_nullable
                  as RideCoordinates,
        eta: null == eta
            ? _self.eta
            : eta // ignore: cast_nullable_to_non_nullable
                  as Duration,
      ),
    );
  }

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RideDriverCopyWith<$Res> get driver {
    return $RideDriverCopyWith<$Res>(_self.driver, (value) {
      return _then(_self.copyWith(driver: value));
    });
  }
}

/// @nodoc

class ShortHopInTransit implements ShortHopBookingState {
  const ShortHopInTransit({
    required this.rideId,
    required this.driver,
    required this.currentLocation,
    required this.destination,
    required this.eta,
  });

  final RideId rideId;
  final RideDriver driver;
  final RideCoordinates currentLocation;
  final RideCoordinates destination;
  final Duration eta;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ShortHopInTransitCopyWith<ShortHopInTransit> get copyWith =>
      _$ShortHopInTransitCopyWithImpl<ShortHopInTransit>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ShortHopInTransit &&
            (identical(other.rideId, rideId) || other.rideId == rideId) &&
            (identical(other.driver, driver) || other.driver == driver) &&
            (identical(other.currentLocation, currentLocation) ||
                other.currentLocation == currentLocation) &&
            (identical(other.destination, destination) ||
                other.destination == destination) &&
            (identical(other.eta, eta) || other.eta == eta));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      rideId,
      driver,
      currentLocation,
      destination,
      eta,
    );
  }

  @override
  String toString() {
    return 'ShortHopBookingState.inTransit(rideId: $rideId, driver: $driver, currentLocation: $currentLocation, destination: $destination, eta: $eta)';
  }
}

/// @nodoc
abstract mixin class $ShortHopInTransitCopyWith<$Res>
    implements $ShortHopBookingStateCopyWith<$Res> {
  factory $ShortHopInTransitCopyWith(
    ShortHopInTransit value,
    $Res Function(ShortHopInTransit) _then,
  ) = _$ShortHopInTransitCopyWithImpl;
  @useResult
  $Res call({
    RideId rideId,
    RideDriver driver,
    RideCoordinates currentLocation,
    RideCoordinates destination,
    Duration eta,
  });

  $RideDriverCopyWith<$Res> get driver;
}

/// @nodoc
class _$ShortHopInTransitCopyWithImpl<$Res>
    implements $ShortHopInTransitCopyWith<$Res> {
  _$ShortHopInTransitCopyWithImpl(this._self, this._then);

  final ShortHopInTransit _self;
  final $Res Function(ShortHopInTransit) _then;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? rideId = null,
    Object? driver = null,
    Object? currentLocation = null,
    Object? destination = null,
    Object? eta = null,
  }) {
    return _then(
      ShortHopInTransit(
        rideId: null == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as RideId,
        driver: null == driver
            ? _self.driver
            : driver // ignore: cast_nullable_to_non_nullable
                  as RideDriver,
        currentLocation: null == currentLocation
            ? _self.currentLocation
            : currentLocation // ignore: cast_nullable_to_non_nullable
                  as RideCoordinates,
        destination: null == destination
            ? _self.destination
            : destination // ignore: cast_nullable_to_non_nullable
                  as RideCoordinates,
        eta: null == eta
            ? _self.eta
            : eta // ignore: cast_nullable_to_non_nullable
                  as Duration,
      ),
    );
  }

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RideDriverCopyWith<$Res> get driver {
    return $RideDriverCopyWith<$Res>(_self.driver, (value) {
      return _then(_self.copyWith(driver: value));
    });
  }
}

/// @nodoc

class ShortHopCompleted implements ShortHopBookingState {
  const ShortHopCompleted({
    required this.rideId,
    required this.fare,
    required this.distance,
  });

  final RideId rideId;
  final FareCents fare;
  final DistanceKm distance;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ShortHopCompletedCopyWith<ShortHopCompleted> get copyWith =>
      _$ShortHopCompletedCopyWithImpl<ShortHopCompleted>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ShortHopCompleted &&
            (identical(other.rideId, rideId) || other.rideId == rideId) &&
            (identical(other.fare, fare) || other.fare == fare) &&
            (identical(other.distance, distance) ||
                other.distance == distance));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, rideId, fare, distance);
  }

  @override
  String toString() {
    return 'ShortHopBookingState.completed(rideId: $rideId, fare: $fare, distance: $distance)';
  }
}

/// @nodoc
abstract mixin class $ShortHopCompletedCopyWith<$Res>
    implements $ShortHopBookingStateCopyWith<$Res> {
  factory $ShortHopCompletedCopyWith(
    ShortHopCompleted value,
    $Res Function(ShortHopCompleted) _then,
  ) = _$ShortHopCompletedCopyWithImpl;
  @useResult
  $Res call({RideId rideId, FareCents fare, DistanceKm distance});
}

/// @nodoc
class _$ShortHopCompletedCopyWithImpl<$Res>
    implements $ShortHopCompletedCopyWith<$Res> {
  _$ShortHopCompletedCopyWithImpl(this._self, this._then);

  final ShortHopCompleted _self;
  final $Res Function(ShortHopCompleted) _then;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? rideId = null,
    Object? fare = null,
    Object? distance = null,
  }) {
    return _then(
      ShortHopCompleted(
        rideId: null == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as RideId,
        fare: null == fare
            ? _self.fare
            : fare // ignore: cast_nullable_to_non_nullable
                  as FareCents,
        distance: null == distance
            ? _self.distance
            : distance // ignore: cast_nullable_to_non_nullable
                  as DistanceKm,
      ),
    );
  }
}

/// @nodoc

class ShortHopCancelled implements ShortHopBookingState {
  const ShortHopCancelled({required this.rideId, required this.reason});

  final RideId rideId;
  final String reason;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ShortHopCancelledCopyWith<ShortHopCancelled> get copyWith =>
      _$ShortHopCancelledCopyWithImpl<ShortHopCancelled>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ShortHopCancelled &&
            (identical(other.rideId, rideId) || other.rideId == rideId) &&
            (identical(other.reason, reason) || other.reason == reason));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, rideId, reason);
  }

  @override
  String toString() {
    return 'ShortHopBookingState.cancelled(rideId: $rideId, reason: $reason)';
  }
}

/// @nodoc
abstract mixin class $ShortHopCancelledCopyWith<$Res>
    implements $ShortHopBookingStateCopyWith<$Res> {
  factory $ShortHopCancelledCopyWith(
    ShortHopCancelled value,
    $Res Function(ShortHopCancelled) _then,
  ) = _$ShortHopCancelledCopyWithImpl;
  @useResult
  $Res call({RideId rideId, String reason});
}

/// @nodoc
class _$ShortHopCancelledCopyWithImpl<$Res>
    implements $ShortHopCancelledCopyWith<$Res> {
  _$ShortHopCancelledCopyWithImpl(this._self, this._then);

  final ShortHopCancelled _self;
  final $Res Function(ShortHopCancelled) _then;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? rideId = null, Object? reason = null}) {
    return _then(
      ShortHopCancelled(
        rideId: null == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as RideId,
        reason: null == reason
            ? _self.reason
            : reason // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class ShortHopFailed implements ShortHopBookingState {
  const ShortHopFailed({required this.message, required this.code});

  final String message;
  final int code;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ShortHopFailedCopyWith<ShortHopFailed> get copyWith =>
      _$ShortHopFailedCopyWithImpl<ShortHopFailed>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ShortHopFailed &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.code, code) || other.code == code));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, message, code);
  }

  @override
  String toString() {
    return 'ShortHopBookingState.failed(message: $message, code: $code)';
  }
}

/// @nodoc
abstract mixin class $ShortHopFailedCopyWith<$Res>
    implements $ShortHopBookingStateCopyWith<$Res> {
  factory $ShortHopFailedCopyWith(
    ShortHopFailed value,
    $Res Function(ShortHopFailed) _then,
  ) = _$ShortHopFailedCopyWithImpl;
  @useResult
  $Res call({String message, int code});
}

/// @nodoc
class _$ShortHopFailedCopyWithImpl<$Res>
    implements $ShortHopFailedCopyWith<$Res> {
  _$ShortHopFailedCopyWithImpl(this._self, this._then);

  final ShortHopFailed _self;
  final $Res Function(ShortHopFailed) _then;

  /// Create a copy of ShortHopBookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? message = null, Object? code = null}) {
    return _then(
      ShortHopFailed(
        message: null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        code: null == code
            ? _self.code
            : code // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
mixin _$RideDriver {
  DriverId get id;
  String get name;
  String get vehicleDescription;
  double get rating;

  /// Create a copy of RideDriver
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideDriverCopyWith<RideDriver> get copyWith =>
      _$RideDriverCopyWithImpl<RideDriver>(this as RideDriver, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as RideDriver;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideDriver &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.vehicleDescription, _this.vehicleDescription) ||
                other.vehicleDescription == _this.vehicleDescription) &&
            (identical(other.rating, _this.rating) ||
                other.rating == _this.rating));
  }

  @override
  int get hashCode {
    final _this = this as RideDriver;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.name,
      _this.vehicleDescription,
      _this.rating,
    );
  }

  @override
  String toString() {
    final _this = this as RideDriver;
    return 'RideDriver(id: ${_this.id}, name: ${_this.name}, vehicleDescription: ${_this.vehicleDescription}, rating: ${_this.rating})';
  }
}

/// @nodoc
abstract mixin class $RideDriverCopyWith<$Res> {
  factory $RideDriverCopyWith(
    RideDriver value,
    $Res Function(RideDriver) _then,
  ) = _$RideDriverCopyWithImpl;
  @useResult
  $Res call({
    DriverId id,
    String name,
    String vehicleDescription,
    double rating,
  });
}

/// @nodoc
class _$RideDriverCopyWithImpl<$Res> implements $RideDriverCopyWith<$Res> {
  _$RideDriverCopyWithImpl(this._self, this._then);

  final RideDriver _self;
  final $Res Function(RideDriver) _then;

  /// Create a copy of RideDriver
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? vehicleDescription = null,
    Object? rating = null,
  }) {
    return _then(
      RideDriver(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as DriverId,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleDescription: null == vehicleDescription
            ? _self.vehicleDescription
            : vehicleDescription // ignore: cast_nullable_to_non_nullable
                  as String,
        rating: null == rating
            ? _self.rating
            : rating // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc

class _RideDriver extends RideDriver {
  const _RideDriver({
    required this.id,
    required this.name,
    required this.vehicleDescription,
    required this.rating,
  }) : super._();

  @override
  final DriverId id;
  @override
  final String name;
  @override
  final String vehicleDescription;
  @override
  final double rating;

  /// Create a copy of RideDriver
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RideDriverCopyWith<_RideDriver> get copyWith =>
      __$RideDriverCopyWithImpl<_RideDriver>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RideDriver &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.vehicleDescription, vehicleDescription) ||
                other.vehicleDescription == vehicleDescription) &&
            (identical(other.rating, rating) || other.rating == rating));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, id, name, vehicleDescription, rating);
  }

  @override
  String toString() {
    return 'RideDriver(id: $id, name: $name, vehicleDescription: $vehicleDescription, rating: $rating)';
  }
}

/// @nodoc
abstract mixin class _$RideDriverCopyWith<$Res>
    implements $RideDriverCopyWith<$Res> {
  factory _$RideDriverCopyWith(
    _RideDriver value,
    $Res Function(_RideDriver) _then,
  ) = __$RideDriverCopyWithImpl;
  @override
  @useResult
  $Res call({
    DriverId id,
    String name,
    String vehicleDescription,
    double rating,
  });
}

/// @nodoc
class __$RideDriverCopyWithImpl<$Res> implements _$RideDriverCopyWith<$Res> {
  __$RideDriverCopyWithImpl(this._self, this._then);

  final _RideDriver _self;
  final $Res Function(_RideDriver) _then;

  /// Create a copy of RideDriver
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? vehicleDescription = null,
    Object? rating = null,
  }) {
    return _then(
      _RideDriver(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as DriverId,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleDescription: null == vehicleDescription
            ? _self.vehicleDescription
            : vehicleDescription // ignore: cast_nullable_to_non_nullable
                  as String,
        rating: null == rating
            ? _self.rating
            : rating // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}
