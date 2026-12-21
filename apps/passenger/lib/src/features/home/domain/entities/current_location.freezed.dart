// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'current_location.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CurrentLocation {
  double get latitude;
  double get longitude;

  /// Create a copy of CurrentLocation
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CurrentLocationCopyWith<CurrentLocation> get copyWith =>
      _$CurrentLocationCopyWithImpl<CurrentLocation>(
        this as CurrentLocation,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as CurrentLocation;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is CurrentLocation &&
            (identical(other.latitude, _this.latitude) ||
                other.latitude == _this.latitude) &&
            (identical(other.longitude, _this.longitude) ||
                other.longitude == _this.longitude));
  }

  @override
  int get hashCode {
    final _this = this as CurrentLocation;
    return Object.hash(runtimeType, _this.latitude, _this.longitude);
  }

  @override
  String toString() {
    final _this = this as CurrentLocation;
    return 'CurrentLocation(latitude: ${_this.latitude}, longitude: ${_this.longitude})';
  }
}

/// @nodoc
abstract mixin class $CurrentLocationCopyWith<$Res> {
  factory $CurrentLocationCopyWith(
    CurrentLocation value,
    $Res Function(CurrentLocation) _then,
  ) = _$CurrentLocationCopyWithImpl;
  @useResult
  $Res call({double latitude, double longitude});
}

/// @nodoc
class _$CurrentLocationCopyWithImpl<$Res>
    implements $CurrentLocationCopyWith<$Res> {
  _$CurrentLocationCopyWithImpl(this._self, this._then);

  final CurrentLocation _self;
  final $Res Function(CurrentLocation) _then;

  /// Create a copy of CurrentLocation
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? latitude = null, Object? longitude = null}) {
    return _then(
      CurrentLocation(
        latitude: null == latitude
            ? _self.latitude
            : latitude // ignore: cast_nullable_to_non_nullable
                  as double,
        longitude: null == longitude
            ? _self.longitude
            : longitude // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc

class _CurrentLocation implements CurrentLocation {
  const _CurrentLocation({required this.latitude, required this.longitude});

  @override
  final double latitude;
  @override
  final double longitude;

  /// Create a copy of CurrentLocation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CurrentLocationCopyWith<_CurrentLocation> get copyWith =>
      __$CurrentLocationCopyWithImpl<_CurrentLocation>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _CurrentLocation &&
            (identical(other.latitude, latitude) ||
                other.latitude == latitude) &&
            (identical(other.longitude, longitude) ||
                other.longitude == longitude));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, latitude, longitude);
  }

  @override
  String toString() {
    return 'CurrentLocation(latitude: $latitude, longitude: $longitude)';
  }
}

/// @nodoc
abstract mixin class _$CurrentLocationCopyWith<$Res>
    implements $CurrentLocationCopyWith<$Res> {
  factory _$CurrentLocationCopyWith(
    _CurrentLocation value,
    $Res Function(_CurrentLocation) _then,
  ) = __$CurrentLocationCopyWithImpl;
  @override
  @useResult
  $Res call({double latitude, double longitude});
}

/// @nodoc
class __$CurrentLocationCopyWithImpl<$Res>
    implements _$CurrentLocationCopyWith<$Res> {
  __$CurrentLocationCopyWithImpl(this._self, this._then);

  final _CurrentLocation _self;
  final $Res Function(_CurrentLocation) _then;

  /// Create a copy of CurrentLocation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? latitude = null, Object? longitude = null}) {
    return _then(
      _CurrentLocation(
        latitude: null == latitude
            ? _self.latitude
            : latitude // ignore: cast_nullable_to_non_nullable
                  as double,
        longitude: null == longitude
            ? _self.longitude
            : longitude // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}
