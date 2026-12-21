// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'track_driver_state.dart';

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

class Idle implements RideState {
  const Idle();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is Idle);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'RideState.idle()';
  }
}

/// @nodoc

class SearchingDriver implements RideState {
  const SearchingDriver({this.driverName});

  final String? driverName;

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
            (identical(other.driverName, driverName) ||
                other.driverName == driverName));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, driverName);
  }

  @override
  String toString() {
    return 'RideState.searchingDriver(driverName: $driverName)';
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
  $Res call({String? driverName});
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
  $Res call({Object? driverName = freezed}) {
    return _then(
      SearchingDriver(
        driverName: freezed == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class DriverEnRoute implements RideState {
  const DriverEnRoute({
    required this.driverLat,
    required this.driverLng,
    required this.progress,
    required this.eta,
    required this.driverName,
    required this.vehiclePlate,
    required this.vehicleType,
    List<List<double>>? routePoints,
    this.status = RideStatus.accepted,
  }) : _routePoints = routePoints;

  final double driverLat;
  final double driverLng;
  final double progress;
  final String eta;
  final String driverName;
  final String vehiclePlate;
  final String vehicleType;
  final List<List<double>>? _routePoints;
  List<List<double>>? get routePoints {
    final value = _routePoints;
    if (value == null) return null;
    if (_routePoints is EqualUnmodifiableListView) return _routePoints;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @JsonKey()
  final RideStatus status;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DriverEnRouteCopyWith<DriverEnRoute> get copyWith =>
      _$DriverEnRouteCopyWithImpl<DriverEnRoute>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DriverEnRoute &&
            (identical(other.driverLat, driverLat) ||
                other.driverLat == driverLat) &&
            (identical(other.driverLng, driverLng) ||
                other.driverLng == driverLng) &&
            (identical(other.progress, progress) ||
                other.progress == progress) &&
            (identical(other.eta, eta) || other.eta == eta) &&
            (identical(other.driverName, driverName) ||
                other.driverName == driverName) &&
            (identical(other.vehiclePlate, vehiclePlate) ||
                other.vehiclePlate == vehiclePlate) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            const DeepCollectionEquality().equals(
              other.routePoints,
              _routePoints,
            ) &&
            (identical(other.status, status) || other.status == status));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      driverLat,
      driverLng,
      progress,
      eta,
      driverName,
      vehiclePlate,
      vehicleType,
      const DeepCollectionEquality().hash(_routePoints),
      status,
    );
  }

  @override
  String toString() {
    return 'RideState.driverEnRoute(driverLat: $driverLat, driverLng: $driverLng, progress: $progress, eta: $eta, driverName: $driverName, vehiclePlate: $vehiclePlate, vehicleType: $vehicleType, routePoints: $routePoints, status: $status)';
  }
}

/// @nodoc
abstract mixin class $DriverEnRouteCopyWith<$Res>
    implements $RideStateCopyWith<$Res> {
  factory $DriverEnRouteCopyWith(
    DriverEnRoute value,
    $Res Function(DriverEnRoute) _then,
  ) = _$DriverEnRouteCopyWithImpl;
  @useResult
  $Res call({
    double driverLat,
    double driverLng,
    double progress,
    String eta,
    String driverName,
    String vehiclePlate,
    String vehicleType,
    List<List<double>>? routePoints,
    RideStatus status,
  });
}

/// @nodoc
class _$DriverEnRouteCopyWithImpl<$Res>
    implements $DriverEnRouteCopyWith<$Res> {
  _$DriverEnRouteCopyWithImpl(this._self, this._then);

  final DriverEnRoute _self;
  final $Res Function(DriverEnRoute) _then;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? driverLat = null,
    Object? driverLng = null,
    Object? progress = null,
    Object? eta = null,
    Object? driverName = null,
    Object? vehiclePlate = null,
    Object? vehicleType = null,
    Object? routePoints = freezed,
    Object? status = null,
  }) {
    return _then(
      DriverEnRoute(
        driverLat: null == driverLat
            ? _self.driverLat
            : driverLat // ignore: cast_nullable_to_non_nullable
                  as double,
        driverLng: null == driverLng
            ? _self.driverLng
            : driverLng // ignore: cast_nullable_to_non_nullable
                  as double,
        progress: null == progress
            ? _self.progress
            : progress // ignore: cast_nullable_to_non_nullable
                  as double,
        eta: null == eta
            ? _self.eta
            : eta // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
        vehiclePlate: null == vehiclePlate
            ? _self.vehiclePlate
            : vehiclePlate // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        routePoints: freezed == routePoints
            ? _self._routePoints
            : routePoints // ignore: cast_nullable_to_non_nullable
                  as List<List<double>>?,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as RideStatus,
      ),
    );
  }
}

/// @nodoc

class TripInProgress implements RideState {
  const TripInProgress({
    required this.driverLat,
    required this.driverLng,
    required this.progress,
    required this.eta,
    required this.driverName,
    required this.vehiclePlate,
    required this.vehicleType,
    List<List<double>>? routePoints,
    this.status = RideStatus.inTransit,
  }) : _routePoints = routePoints;

  final double driverLat;
  final double driverLng;
  final double progress;
  final String eta;
  final String driverName;
  final String vehiclePlate;
  final String vehicleType;
  final List<List<double>>? _routePoints;
  List<List<double>>? get routePoints {
    final value = _routePoints;
    if (value == null) return null;
    if (_routePoints is EqualUnmodifiableListView) return _routePoints;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @JsonKey()
  final RideStatus status;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TripInProgressCopyWith<TripInProgress> get copyWith =>
      _$TripInProgressCopyWithImpl<TripInProgress>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TripInProgress &&
            (identical(other.driverLat, driverLat) ||
                other.driverLat == driverLat) &&
            (identical(other.driverLng, driverLng) ||
                other.driverLng == driverLng) &&
            (identical(other.progress, progress) ||
                other.progress == progress) &&
            (identical(other.eta, eta) || other.eta == eta) &&
            (identical(other.driverName, driverName) ||
                other.driverName == driverName) &&
            (identical(other.vehiclePlate, vehiclePlate) ||
                other.vehiclePlate == vehiclePlate) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            const DeepCollectionEquality().equals(
              other.routePoints,
              _routePoints,
            ) &&
            (identical(other.status, status) || other.status == status));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      driverLat,
      driverLng,
      progress,
      eta,
      driverName,
      vehiclePlate,
      vehicleType,
      const DeepCollectionEquality().hash(_routePoints),
      status,
    );
  }

  @override
  String toString() {
    return 'RideState.tripInProgress(driverLat: $driverLat, driverLng: $driverLng, progress: $progress, eta: $eta, driverName: $driverName, vehiclePlate: $vehiclePlate, vehicleType: $vehicleType, routePoints: $routePoints, status: $status)';
  }
}

/// @nodoc
abstract mixin class $TripInProgressCopyWith<$Res>
    implements $RideStateCopyWith<$Res> {
  factory $TripInProgressCopyWith(
    TripInProgress value,
    $Res Function(TripInProgress) _then,
  ) = _$TripInProgressCopyWithImpl;
  @useResult
  $Res call({
    double driverLat,
    double driverLng,
    double progress,
    String eta,
    String driverName,
    String vehiclePlate,
    String vehicleType,
    List<List<double>>? routePoints,
    RideStatus status,
  });
}

/// @nodoc
class _$TripInProgressCopyWithImpl<$Res>
    implements $TripInProgressCopyWith<$Res> {
  _$TripInProgressCopyWithImpl(this._self, this._then);

  final TripInProgress _self;
  final $Res Function(TripInProgress) _then;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? driverLat = null,
    Object? driverLng = null,
    Object? progress = null,
    Object? eta = null,
    Object? driverName = null,
    Object? vehiclePlate = null,
    Object? vehicleType = null,
    Object? routePoints = freezed,
    Object? status = null,
  }) {
    return _then(
      TripInProgress(
        driverLat: null == driverLat
            ? _self.driverLat
            : driverLat // ignore: cast_nullable_to_non_nullable
                  as double,
        driverLng: null == driverLng
            ? _self.driverLng
            : driverLng // ignore: cast_nullable_to_non_nullable
                  as double,
        progress: null == progress
            ? _self.progress
            : progress // ignore: cast_nullable_to_non_nullable
                  as double,
        eta: null == eta
            ? _self.eta
            : eta // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
        vehiclePlate: null == vehiclePlate
            ? _self.vehiclePlate
            : vehiclePlate // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        routePoints: freezed == routePoints
            ? _self._routePoints
            : routePoints // ignore: cast_nullable_to_non_nullable
                  as List<List<double>>?,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as RideStatus,
      ),
    );
  }
}

/// @nodoc

class TripCompleted implements RideState {
  const TripCompleted({required this.driverId, required this.driverName});

  final String driverId;
  final String driverName;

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
            (identical(other.driverId, driverId) ||
                other.driverId == driverId) &&
            (identical(other.driverName, driverName) ||
                other.driverName == driverName));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, driverId, driverName);
  }

  @override
  String toString() {
    return 'RideState.tripCompleted(driverId: $driverId, driverName: $driverName)';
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
  $Res call({String driverId, String driverName});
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
  $Res call({Object? driverId = null, Object? driverName = null}) {
    return _then(
      TripCompleted(
        driverId: null == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class TrackDriverFailed implements RideState, RideFailed {
  const TrackDriverFailed(this.message);

  final String message;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TrackDriverFailedCopyWith<TrackDriverFailed> get copyWith =>
      _$TrackDriverFailedCopyWithImpl<TrackDriverFailed>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TrackDriverFailed &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, message);
  }

  @override
  String toString() {
    return 'RideState.failed(message: $message)';
  }
}

/// @nodoc
abstract mixin class $TrackDriverFailedCopyWith<$Res>
    implements $RideStateCopyWith<$Res> {
  factory $TrackDriverFailedCopyWith(
    TrackDriverFailed value,
    $Res Function(TrackDriverFailed) _then,
  ) = _$TrackDriverFailedCopyWithImpl;
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$TrackDriverFailedCopyWithImpl<$Res>
    implements $TrackDriverFailedCopyWith<$Res> {
  _$TrackDriverFailedCopyWithImpl(this._self, this._then);

  final TrackDriverFailed _self;
  final $Res Function(TrackDriverFailed) _then;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? message = null}) {
    return _then(
      TrackDriverFailed(
        null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class TrackDriverCanceled
    with _CanceledMessage
    implements RideState, RideFailed {
  const TrackDriverCanceled({this.canceledByPassenger = true});

  @JsonKey()
  final bool canceledByPassenger;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TrackDriverCanceledCopyWith<TrackDriverCanceled> get copyWith =>
      _$TrackDriverCanceledCopyWithImpl<TrackDriverCanceled>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TrackDriverCanceled &&
            (identical(other.canceledByPassenger, canceledByPassenger) ||
                other.canceledByPassenger == canceledByPassenger));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, canceledByPassenger);
  }

  @override
  String toString() {
    return 'RideState.canceled(canceledByPassenger: $canceledByPassenger)';
  }
}

/// @nodoc
abstract mixin class $TrackDriverCanceledCopyWith<$Res>
    implements $RideStateCopyWith<$Res> {
  factory $TrackDriverCanceledCopyWith(
    TrackDriverCanceled value,
    $Res Function(TrackDriverCanceled) _then,
  ) = _$TrackDriverCanceledCopyWithImpl;
  @useResult
  $Res call({bool canceledByPassenger});
}

/// @nodoc
class _$TrackDriverCanceledCopyWithImpl<$Res>
    implements $TrackDriverCanceledCopyWith<$Res> {
  _$TrackDriverCanceledCopyWithImpl(this._self, this._then);

  final TrackDriverCanceled _self;
  final $Res Function(TrackDriverCanceled) _then;

  /// Create a copy of RideState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? canceledByPassenger = null}) {
    return _then(
      TrackDriverCanceled(
        canceledByPassenger: null == canceledByPassenger
            ? _self.canceledByPassenger
            : canceledByPassenger // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class TrackDriverEmergencyStopped
    with _EmergencyStoppedMessage
    implements RideState, RideFailed {
  const TrackDriverEmergencyStopped();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TrackDriverEmergencyStopped);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'RideState.emergencyStopped()';
  }
}
