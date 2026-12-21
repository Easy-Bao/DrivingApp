// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'driver_location.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DriverLocation {
  double get latitude;
  double get longitude;
  DateTime? get observedAt;

  /// Create a copy of DriverLocation
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DriverLocationCopyWith<DriverLocation> get copyWith =>
      _$DriverLocationCopyWithImpl<DriverLocation>(
        this as DriverLocation,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as DriverLocation;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DriverLocation &&
            (identical(other.latitude, _this.latitude) ||
                other.latitude == _this.latitude) &&
            (identical(other.longitude, _this.longitude) ||
                other.longitude == _this.longitude) &&
            (identical(other.observedAt, _this.observedAt) ||
                other.observedAt == _this.observedAt));
  }

  @override
  int get hashCode {
    final _this = this as DriverLocation;
    return Object.hash(
      runtimeType,
      _this.latitude,
      _this.longitude,
      _this.observedAt,
    );
  }

  @override
  String toString() {
    final _this = this as DriverLocation;
    return 'DriverLocation(latitude: ${_this.latitude}, longitude: ${_this.longitude}, observedAt: ${_this.observedAt})';
  }
}

/// @nodoc
abstract mixin class $DriverLocationCopyWith<$Res> {
  factory $DriverLocationCopyWith(
    DriverLocation value,
    $Res Function(DriverLocation) _then,
  ) = _$DriverLocationCopyWithImpl;
  @useResult
  $Res call({double latitude, double longitude, DateTime? observedAt});
}

/// @nodoc
class _$DriverLocationCopyWithImpl<$Res>
    implements $DriverLocationCopyWith<$Res> {
  _$DriverLocationCopyWithImpl(this._self, this._then);

  final DriverLocation _self;
  final $Res Function(DriverLocation) _then;

  /// Create a copy of DriverLocation
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? latitude = null,
    Object? longitude = null,
    Object? observedAt = freezed,
  }) {
    return _then(
      DriverLocation(
        latitude: null == latitude
            ? _self.latitude
            : latitude // ignore: cast_nullable_to_non_nullable
                  as double,
        longitude: null == longitude
            ? _self.longitude
            : longitude // ignore: cast_nullable_to_non_nullable
                  as double,
        observedAt: freezed == observedAt
            ? _self.observedAt
            : observedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc

class _DriverLocation implements DriverLocation {
  const _DriverLocation({
    required this.latitude,
    required this.longitude,
    this.observedAt,
  });

  @override
  final double latitude;
  @override
  final double longitude;
  @override
  final DateTime? observedAt;

  /// Create a copy of DriverLocation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DriverLocationCopyWith<_DriverLocation> get copyWith =>
      __$DriverLocationCopyWithImpl<_DriverLocation>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DriverLocation &&
            (identical(other.latitude, latitude) ||
                other.latitude == latitude) &&
            (identical(other.longitude, longitude) ||
                other.longitude == longitude) &&
            (identical(other.observedAt, observedAt) ||
                other.observedAt == observedAt));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, latitude, longitude, observedAt);
  }

  @override
  String toString() {
    return 'DriverLocation(latitude: $latitude, longitude: $longitude, observedAt: $observedAt)';
  }
}

/// @nodoc
abstract mixin class _$DriverLocationCopyWith<$Res>
    implements $DriverLocationCopyWith<$Res> {
  factory _$DriverLocationCopyWith(
    _DriverLocation value,
    $Res Function(_DriverLocation) _then,
  ) = __$DriverLocationCopyWithImpl;
  @override
  @useResult
  $Res call({double latitude, double longitude, DateTime? observedAt});
}

/// @nodoc
class __$DriverLocationCopyWithImpl<$Res>
    implements _$DriverLocationCopyWith<$Res> {
  __$DriverLocationCopyWithImpl(this._self, this._then);

  final _DriverLocation _self;
  final $Res Function(_DriverLocation) _then;

  /// Create a copy of DriverLocation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? latitude = null,
    Object? longitude = null,
    Object? observedAt = freezed,
  }) {
    return _then(
      _DriverLocation(
        latitude: null == latitude
            ? _self.latitude
            : latitude // ignore: cast_nullable_to_non_nullable
                  as double,
        longitude: null == longitude
            ? _self.longitude
            : longitude // ignore: cast_nullable_to_non_nullable
                  as double,
        observedAt: freezed == observedAt
            ? _self.observedAt
            : observedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}
