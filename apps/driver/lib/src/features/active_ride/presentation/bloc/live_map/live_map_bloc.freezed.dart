// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'live_map_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LiveMapState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is LiveMapState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'LiveMapState()';
  }
}

/// @nodoc
class $LiveMapStateCopyWith<$Res> {
  $LiveMapStateCopyWith(LiveMapState _, $Res Function(LiveMapState) __);
}

/// @nodoc

class LiveMapInitial implements LiveMapState {
  const LiveMapInitial();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is LiveMapInitial);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'LiveMapState.initial()';
  }
}

/// @nodoc

class LiveMapReady implements LiveMapState {
  const LiveMapReady(this.currentLatitude, this.currentLongitude);

  final double currentLatitude;
  final double currentLongitude;

  /// Create a copy of LiveMapState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LiveMapReadyCopyWith<LiveMapReady> get copyWith =>
      _$LiveMapReadyCopyWithImpl<LiveMapReady>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LiveMapReady &&
            (identical(other.currentLatitude, currentLatitude) ||
                other.currentLatitude == currentLatitude) &&
            (identical(other.currentLongitude, currentLongitude) ||
                other.currentLongitude == currentLongitude));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, currentLatitude, currentLongitude);
  }

  @override
  String toString() {
    return 'LiveMapState.ready(currentLatitude: $currentLatitude, currentLongitude: $currentLongitude)';
  }
}

/// @nodoc
abstract mixin class $LiveMapReadyCopyWith<$Res>
    implements $LiveMapStateCopyWith<$Res> {
  factory $LiveMapReadyCopyWith(
    LiveMapReady value,
    $Res Function(LiveMapReady) _then,
  ) = _$LiveMapReadyCopyWithImpl;
  @useResult
  $Res call({double currentLatitude, double currentLongitude});
}

/// @nodoc
class _$LiveMapReadyCopyWithImpl<$Res> implements $LiveMapReadyCopyWith<$Res> {
  _$LiveMapReadyCopyWithImpl(this._self, this._then);

  final LiveMapReady _self;
  final $Res Function(LiveMapReady) _then;

  /// Create a copy of LiveMapState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? currentLatitude = null, Object? currentLongitude = null}) {
    return _then(
      LiveMapReady(
        null == currentLatitude
            ? _self.currentLatitude
            : currentLatitude // ignore: cast_nullable_to_non_nullable
                  as double,
        null == currentLongitude
            ? _self.currentLongitude
            : currentLongitude // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc

class LiveMapRouteUpdated implements LiveMapState {
  const LiveMapRouteUpdated({
    required this.driverLatitude,
    required this.driverLongitude,
    required this.passengerLatitude,
    required this.passengerLongitude,
    this.distanceKm,
    this.durationSeconds,
  });

  final double driverLatitude;
  final double driverLongitude;
  final double? passengerLatitude;
  final double? passengerLongitude;
  final double? distanceKm;
  final int? durationSeconds;

  /// Create a copy of LiveMapState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LiveMapRouteUpdatedCopyWith<LiveMapRouteUpdated> get copyWith =>
      _$LiveMapRouteUpdatedCopyWithImpl<LiveMapRouteUpdated>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LiveMapRouteUpdated &&
            (identical(other.driverLatitude, driverLatitude) ||
                other.driverLatitude == driverLatitude) &&
            (identical(other.driverLongitude, driverLongitude) ||
                other.driverLongitude == driverLongitude) &&
            (identical(other.passengerLatitude, passengerLatitude) ||
                other.passengerLatitude == passengerLatitude) &&
            (identical(other.passengerLongitude, passengerLongitude) ||
                other.passengerLongitude == passengerLongitude) &&
            (identical(other.distanceKm, distanceKm) ||
                other.distanceKm == distanceKm) &&
            (identical(other.durationSeconds, durationSeconds) ||
                other.durationSeconds == durationSeconds));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      driverLatitude,
      driverLongitude,
      passengerLatitude,
      passengerLongitude,
      distanceKm,
      durationSeconds,
    );
  }

  @override
  String toString() {
    return 'LiveMapState.routeUpdated(driverLatitude: $driverLatitude, driverLongitude: $driverLongitude, passengerLatitude: $passengerLatitude, passengerLongitude: $passengerLongitude, distanceKm: $distanceKm, durationSeconds: $durationSeconds)';
  }
}

/// @nodoc
abstract mixin class $LiveMapRouteUpdatedCopyWith<$Res>
    implements $LiveMapStateCopyWith<$Res> {
  factory $LiveMapRouteUpdatedCopyWith(
    LiveMapRouteUpdated value,
    $Res Function(LiveMapRouteUpdated) _then,
  ) = _$LiveMapRouteUpdatedCopyWithImpl;
  @useResult
  $Res call({
    double driverLatitude,
    double driverLongitude,
    double? passengerLatitude,
    double? passengerLongitude,
    double? distanceKm,
    int? durationSeconds,
  });
}

/// @nodoc
class _$LiveMapRouteUpdatedCopyWithImpl<$Res>
    implements $LiveMapRouteUpdatedCopyWith<$Res> {
  _$LiveMapRouteUpdatedCopyWithImpl(this._self, this._then);

  final LiveMapRouteUpdated _self;
  final $Res Function(LiveMapRouteUpdated) _then;

  /// Create a copy of LiveMapState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? driverLatitude = null,
    Object? driverLongitude = null,
    Object? passengerLatitude = freezed,
    Object? passengerLongitude = freezed,
    Object? distanceKm = freezed,
    Object? durationSeconds = freezed,
  }) {
    return _then(
      LiveMapRouteUpdated(
        driverLatitude: null == driverLatitude
            ? _self.driverLatitude
            : driverLatitude // ignore: cast_nullable_to_non_nullable
                  as double,
        driverLongitude: null == driverLongitude
            ? _self.driverLongitude
            : driverLongitude // ignore: cast_nullable_to_non_nullable
                  as double,
        passengerLatitude: freezed == passengerLatitude
            ? _self.passengerLatitude
            : passengerLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        passengerLongitude: freezed == passengerLongitude
            ? _self.passengerLongitude
            : passengerLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        distanceKm: freezed == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double?,
        durationSeconds: freezed == durationSeconds
            ? _self.durationSeconds
            : durationSeconds // ignore: cast_nullable_to_non_nullable
                  as int?,
      ),
    );
  }
}
