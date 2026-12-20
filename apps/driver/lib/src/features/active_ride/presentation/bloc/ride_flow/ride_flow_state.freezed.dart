// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ride_flow_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RideState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is RideState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'RideState()';
  }
}

/// @nodoc
class $RideStateCopyWith<$Res> {
  $RideStateCopyWith(RideState _, $Res Function(RideState) __);
}

/// @nodoc

class RideFlowInitial implements RideState, Idle {
  const RideFlowInitial();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is RideFlowInitial);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'RideState.initial()';
  }
}

/// @nodoc

class SearchingDriver implements RideState {
  const SearchingDriver({this.passengerName});

  final String? passengerName;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SearchingDriverCopyWith<SearchingDriver> get copyWith =>
      _$SearchingDriverCopyWithImpl<SearchingDriver>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SearchingDriver &&
            (identical(other.passengerName, passengerName) ||
                other.passengerName == passengerName));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, passengerName);
  }

  @override
  String toString() {
    return 'RideState.searchingDriver(passengerName: $passengerName)';
  }
}

/// @nodoc
abstract mixin class $SearchingDriverCopyWith<$Res>
    implements $RideStateCopyWith<$Res> {
  factory $SearchingDriverCopyWith(
    SearchingDriver value,
    $Res Function(SearchingDriver) _then,
  ) = _$SearchingDriverCopyWithImpl;
  @useResult
  $Res call({String? passengerName});
}

/// @nodoc
class _$SearchingDriverCopyWithImpl<$Res>
    implements $SearchingDriverCopyWith<$Res> {
  _$SearchingDriverCopyWithImpl(this._self, this._then);

  final SearchingDriver _self;
  final $Res Function(SearchingDriver) _then;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? passengerName = freezed}) {
    return _then(
      SearchingDriver(
        passengerName: freezed == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class RideFlowNavigatingToPickup
    with _NotWaitingAtPickup
    implements RideState, DriverEnRoute {
  const RideFlowNavigatingToPickup({
    required this.passengerName,
    this.pickupLatitude,
    this.pickupLongitude,
    this.destinationLatitude,
    this.destinationLongitude,
  });

  final String passengerName;
  final double? pickupLatitude;
  final double? pickupLongitude;
  final double? destinationLatitude;
  final double? destinationLongitude;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideFlowNavigatingToPickupCopyWith<RideFlowNavigatingToPickup>
  get copyWith =>
      _$RideFlowNavigatingToPickupCopyWithImpl<RideFlowNavigatingToPickup>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideFlowNavigatingToPickup &&
            (identical(other.passengerName, passengerName) ||
                other.passengerName == passengerName) &&
            (identical(other.pickupLatitude, pickupLatitude) ||
                other.pickupLatitude == pickupLatitude) &&
            (identical(other.pickupLongitude, pickupLongitude) ||
                other.pickupLongitude == pickupLongitude) &&
            (identical(other.destinationLatitude, destinationLatitude) ||
                other.destinationLatitude == destinationLatitude) &&
            (identical(other.destinationLongitude, destinationLongitude) ||
                other.destinationLongitude == destinationLongitude));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      passengerName,
      pickupLatitude,
      pickupLongitude,
      destinationLatitude,
      destinationLongitude,
    );
  }

  @override
  String toString() {
    return 'RideState.navigatingToPickup(passengerName: $passengerName, pickupLatitude: $pickupLatitude, pickupLongitude: $pickupLongitude, destinationLatitude: $destinationLatitude, destinationLongitude: $destinationLongitude)';
  }
}

/// @nodoc
abstract mixin class $RideFlowNavigatingToPickupCopyWith<$Res>
    implements $RideStateCopyWith<$Res> {
  factory $RideFlowNavigatingToPickupCopyWith(
    RideFlowNavigatingToPickup value,
    $Res Function(RideFlowNavigatingToPickup) _then,
  ) = _$RideFlowNavigatingToPickupCopyWithImpl;
  @useResult
  $Res call({
    String passengerName,
    double? pickupLatitude,
    double? pickupLongitude,
    double? destinationLatitude,
    double? destinationLongitude,
  });
}

/// @nodoc
class _$RideFlowNavigatingToPickupCopyWithImpl<$Res>
    implements $RideFlowNavigatingToPickupCopyWith<$Res> {
  _$RideFlowNavigatingToPickupCopyWithImpl(this._self, this._then);

  final RideFlowNavigatingToPickup _self;
  final $Res Function(RideFlowNavigatingToPickup) _then;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? passengerName = null,
    Object? pickupLatitude = freezed,
    Object? pickupLongitude = freezed,
    Object? destinationLatitude = freezed,
    Object? destinationLongitude = freezed,
  }) {
    return _then(
      RideFlowNavigatingToPickup(
        passengerName: null == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String,
        pickupLatitude: freezed == pickupLatitude
            ? _self.pickupLatitude
            : pickupLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        pickupLongitude: freezed == pickupLongitude
            ? _self.pickupLongitude
            : pickupLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        destinationLatitude: freezed == destinationLatitude
            ? _self.destinationLatitude
            : destinationLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        destinationLongitude: freezed == destinationLongitude
            ? _self.destinationLongitude
            : destinationLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc

class RideFlowWaitingPassenger implements RideState, DriverEnRoute {
  const RideFlowWaitingPassenger({
    required this.passengerName,
    required this.waitTimeSeconds,
    this.pickupLatitude,
    this.pickupLongitude,
    this.destinationLatitude,
    this.destinationLongitude,
  });

  final String passengerName;
  final int? waitTimeSeconds;
  final double? pickupLatitude;
  final double? pickupLongitude;
  final double? destinationLatitude;
  final double? destinationLongitude;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideFlowWaitingPassengerCopyWith<RideFlowWaitingPassenger> get copyWith =>
      _$RideFlowWaitingPassengerCopyWithImpl<RideFlowWaitingPassenger>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideFlowWaitingPassenger &&
            (identical(other.passengerName, passengerName) ||
                other.passengerName == passengerName) &&
            (identical(other.waitTimeSeconds, waitTimeSeconds) ||
                other.waitTimeSeconds == waitTimeSeconds) &&
            (identical(other.pickupLatitude, pickupLatitude) ||
                other.pickupLatitude == pickupLatitude) &&
            (identical(other.pickupLongitude, pickupLongitude) ||
                other.pickupLongitude == pickupLongitude) &&
            (identical(other.destinationLatitude, destinationLatitude) ||
                other.destinationLatitude == destinationLatitude) &&
            (identical(other.destinationLongitude, destinationLongitude) ||
                other.destinationLongitude == destinationLongitude));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      passengerName,
      waitTimeSeconds,
      pickupLatitude,
      pickupLongitude,
      destinationLatitude,
      destinationLongitude,
    );
  }

  @override
  String toString() {
    return 'RideState.waitingPassenger(passengerName: $passengerName, waitTimeSeconds: $waitTimeSeconds, pickupLatitude: $pickupLatitude, pickupLongitude: $pickupLongitude, destinationLatitude: $destinationLatitude, destinationLongitude: $destinationLongitude)';
  }
}

/// @nodoc
abstract mixin class $RideFlowWaitingPassengerCopyWith<$Res>
    implements $RideStateCopyWith<$Res> {
  factory $RideFlowWaitingPassengerCopyWith(
    RideFlowWaitingPassenger value,
    $Res Function(RideFlowWaitingPassenger) _then,
  ) = _$RideFlowWaitingPassengerCopyWithImpl;
  @useResult
  $Res call({
    String passengerName,
    int? waitTimeSeconds,
    double? pickupLatitude,
    double? pickupLongitude,
    double? destinationLatitude,
    double? destinationLongitude,
  });
}

/// @nodoc
class _$RideFlowWaitingPassengerCopyWithImpl<$Res>
    implements $RideFlowWaitingPassengerCopyWith<$Res> {
  _$RideFlowWaitingPassengerCopyWithImpl(this._self, this._then);

  final RideFlowWaitingPassenger _self;
  final $Res Function(RideFlowWaitingPassenger) _then;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? passengerName = null,
    Object? waitTimeSeconds = freezed,
    Object? pickupLatitude = freezed,
    Object? pickupLongitude = freezed,
    Object? destinationLatitude = freezed,
    Object? destinationLongitude = freezed,
  }) {
    return _then(
      RideFlowWaitingPassenger(
        passengerName: null == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String,
        waitTimeSeconds: freezed == waitTimeSeconds
            ? _self.waitTimeSeconds
            : waitTimeSeconds // ignore: cast_nullable_to_non_nullable
                  as int?,
        pickupLatitude: freezed == pickupLatitude
            ? _self.pickupLatitude
            : pickupLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        pickupLongitude: freezed == pickupLongitude
            ? _self.pickupLongitude
            : pickupLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        destinationLatitude: freezed == destinationLatitude
            ? _self.destinationLatitude
            : destinationLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        destinationLongitude: freezed == destinationLongitude
            ? _self.destinationLongitude
            : destinationLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc

class RideFlowInTransit implements RideState, TripInProgress {
  const RideFlowInTransit({
    required this.passengerName,
    this.destinationLatitude,
    this.destinationLongitude,
    this.distanceKm,
    this.passengerLatitude,
    this.passengerLongitude,
  });

  final String passengerName;
  final double? destinationLatitude;
  final double? destinationLongitude;
  final double? distanceKm;
  final double? passengerLatitude;
  final double? passengerLongitude;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideFlowInTransitCopyWith<RideFlowInTransit> get copyWith =>
      _$RideFlowInTransitCopyWithImpl<RideFlowInTransit>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideFlowInTransit &&
            (identical(other.passengerName, passengerName) ||
                other.passengerName == passengerName) &&
            (identical(other.destinationLatitude, destinationLatitude) ||
                other.destinationLatitude == destinationLatitude) &&
            (identical(other.destinationLongitude, destinationLongitude) ||
                other.destinationLongitude == destinationLongitude) &&
            (identical(other.distanceKm, distanceKm) ||
                other.distanceKm == distanceKm) &&
            (identical(other.passengerLatitude, passengerLatitude) ||
                other.passengerLatitude == passengerLatitude) &&
            (identical(other.passengerLongitude, passengerLongitude) ||
                other.passengerLongitude == passengerLongitude));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      passengerName,
      destinationLatitude,
      destinationLongitude,
      distanceKm,
      passengerLatitude,
      passengerLongitude,
    );
  }

  @override
  String toString() {
    return 'RideState.inTransit(passengerName: $passengerName, destinationLatitude: $destinationLatitude, destinationLongitude: $destinationLongitude, distanceKm: $distanceKm, passengerLatitude: $passengerLatitude, passengerLongitude: $passengerLongitude)';
  }
}

/// @nodoc
abstract mixin class $RideFlowInTransitCopyWith<$Res>
    implements $RideStateCopyWith<$Res> {
  factory $RideFlowInTransitCopyWith(
    RideFlowInTransit value,
    $Res Function(RideFlowInTransit) _then,
  ) = _$RideFlowInTransitCopyWithImpl;
  @useResult
  $Res call({
    String passengerName,
    double? destinationLatitude,
    double? destinationLongitude,
    double? distanceKm,
    double? passengerLatitude,
    double? passengerLongitude,
  });
}

/// @nodoc
class _$RideFlowInTransitCopyWithImpl<$Res>
    implements $RideFlowInTransitCopyWith<$Res> {
  _$RideFlowInTransitCopyWithImpl(this._self, this._then);

  final RideFlowInTransit _self;
  final $Res Function(RideFlowInTransit) _then;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? passengerName = null,
    Object? destinationLatitude = freezed,
    Object? destinationLongitude = freezed,
    Object? distanceKm = freezed,
    Object? passengerLatitude = freezed,
    Object? passengerLongitude = freezed,
  }) {
    return _then(
      RideFlowInTransit(
        passengerName: null == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String,
        destinationLatitude: freezed == destinationLatitude
            ? _self.destinationLatitude
            : destinationLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        destinationLongitude: freezed == destinationLongitude
            ? _self.destinationLongitude
            : destinationLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        distanceKm: freezed == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double?,
        passengerLatitude: freezed == passengerLatitude
            ? _self.passengerLatitude
            : passengerLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        passengerLongitude: freezed == passengerLongitude
            ? _self.passengerLongitude
            : passengerLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc

class TripCompleted implements RideState {
  const TripCompleted({required this.fare});

  final double fare;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TripCompletedCopyWith<TripCompleted> get copyWith =>
      _$TripCompletedCopyWithImpl<TripCompleted>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TripCompleted &&
            (identical(other.fare, fare) || other.fare == fare));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, fare);
  }

  @override
  String toString() {
    return 'RideState.completed(fare: $fare)';
  }
}

/// @nodoc
abstract mixin class $TripCompletedCopyWith<$Res>
    implements $RideStateCopyWith<$Res> {
  factory $TripCompletedCopyWith(
    TripCompleted value,
    $Res Function(TripCompleted) _then,
  ) = _$TripCompletedCopyWithImpl;
  @useResult
  $Res call({double fare});
}

/// @nodoc
class _$TripCompletedCopyWithImpl<$Res>
    implements $TripCompletedCopyWith<$Res> {
  _$TripCompletedCopyWithImpl(this._self, this._then);

  final TripCompleted _self;
  final $Res Function(TripCompleted) _then;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? fare = null}) {
    return _then(
      TripCompleted(
        fare: null == fare
            ? _self.fare
            : fare // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc

class RideFlowError implements RideState, RideFailed {
  const RideFlowError(this.message);

  final String message;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideFlowErrorCopyWith<RideFlowError> get copyWith =>
      _$RideFlowErrorCopyWithImpl<RideFlowError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideFlowError &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, message);
  }

  @override
  String toString() {
    return 'RideState.error(message: $message)';
  }
}

/// @nodoc
abstract mixin class $RideFlowErrorCopyWith<$Res>
    implements $RideStateCopyWith<$Res> {
  factory $RideFlowErrorCopyWith(
    RideFlowError value,
    $Res Function(RideFlowError) _then,
  ) = _$RideFlowErrorCopyWithImpl;
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$RideFlowErrorCopyWithImpl<$Res>
    implements $RideFlowErrorCopyWith<$Res> {
  _$RideFlowErrorCopyWithImpl(this._self, this._then);

  final RideFlowError _self;
  final $Res Function(RideFlowError) _then;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? message = null}) {
    return _then(
      RideFlowError(
        null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class RideFlowTerminal implements RideState, RideFailed {
  const RideFlowTerminal({
    required this.rideId,
    required this.status,
    required this.message,
  });

  final String rideId;
  final String status;
  final String message;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideFlowTerminalCopyWith<RideFlowTerminal> get copyWith =>
      _$RideFlowTerminalCopyWithImpl<RideFlowTerminal>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideFlowTerminal &&
            (identical(other.rideId, rideId) || other.rideId == rideId) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, rideId, status, message);
  }

  @override
  String toString() {
    return 'RideState.terminal(rideId: $rideId, status: $status, message: $message)';
  }
}

/// @nodoc
abstract mixin class $RideFlowTerminalCopyWith<$Res>
    implements $RideStateCopyWith<$Res> {
  factory $RideFlowTerminalCopyWith(
    RideFlowTerminal value,
    $Res Function(RideFlowTerminal) _then,
  ) = _$RideFlowTerminalCopyWithImpl;
  @useResult
  $Res call({String rideId, String status, String message});
}

/// @nodoc
class _$RideFlowTerminalCopyWithImpl<$Res>
    implements $RideFlowTerminalCopyWith<$Res> {
  _$RideFlowTerminalCopyWithImpl(this._self, this._then);

  final RideFlowTerminal _self;
  final $Res Function(RideFlowTerminal) _then;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? rideId = null,
    Object? status = null,
    Object? message = null,
  }) {
    return _then(
      RideFlowTerminal(
        rideId: null == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        message: null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
