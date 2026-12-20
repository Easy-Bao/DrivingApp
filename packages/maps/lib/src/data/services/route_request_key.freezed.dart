// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'route_request_key.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RouteRequestKey {
  String get originLatitude;
  String get originLongitude;
  String get destinationLatitude;
  String get destinationLongitude;
  RoutePreference get preference;
  RouteProfile get profile;
  String get excludePoints;

  /// Create a copy of RouteRequestKey
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RouteRequestKeyCopyWith<RouteRequestKey> get copyWith =>
      _$RouteRequestKeyCopyWithImpl<RouteRequestKey>(
        this as RouteRequestKey,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as RouteRequestKey;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RouteRequestKey &&
            (identical(other.originLatitude, _this.originLatitude) ||
                other.originLatitude == _this.originLatitude) &&
            (identical(other.originLongitude, _this.originLongitude) ||
                other.originLongitude == _this.originLongitude) &&
            (identical(other.destinationLatitude, _this.destinationLatitude) ||
                other.destinationLatitude == _this.destinationLatitude) &&
            (identical(
                  other.destinationLongitude,
                  _this.destinationLongitude,
                ) ||
                other.destinationLongitude == _this.destinationLongitude) &&
            (identical(other.preference, _this.preference) ||
                other.preference == _this.preference) &&
            (identical(other.profile, _this.profile) ||
                other.profile == _this.profile) &&
            (identical(other.excludePoints, _this.excludePoints) ||
                other.excludePoints == _this.excludePoints));
  }

  @override
  int get hashCode {
    final _this = this as RouteRequestKey;
    return Object.hash(
      runtimeType,
      _this.originLatitude,
      _this.originLongitude,
      _this.destinationLatitude,
      _this.destinationLongitude,
      _this.preference,
      _this.profile,
      _this.excludePoints,
    );
  }

  @override
  String toString() {
    final _this = this as RouteRequestKey;
    return 'RouteRequestKey(originLatitude: ${_this.originLatitude}, originLongitude: ${_this.originLongitude}, destinationLatitude: ${_this.destinationLatitude}, destinationLongitude: ${_this.destinationLongitude}, preference: ${_this.preference}, profile: ${_this.profile}, excludePoints: ${_this.excludePoints})';
  }
}

/// @nodoc
abstract mixin class $RouteRequestKeyCopyWith<$Res> {
  factory $RouteRequestKeyCopyWith(
    RouteRequestKey value,
    $Res Function(RouteRequestKey) _then,
  ) = _$RouteRequestKeyCopyWithImpl;
  @useResult
  $Res call({
    String originLatitude,
    String originLongitude,
    String destinationLatitude,
    String destinationLongitude,
    RoutePreference preference,
    RouteProfile profile,
    String excludePoints,
  });
}

/// @nodoc
class _$RouteRequestKeyCopyWithImpl<$Res>
    implements $RouteRequestKeyCopyWith<$Res> {
  _$RouteRequestKeyCopyWithImpl(this._self, this._then);

  final RouteRequestKey _self;
  final $Res Function(RouteRequestKey) _then;

  /// Create a copy of RouteRequestKey
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? originLatitude = null,
    Object? originLongitude = null,
    Object? destinationLatitude = null,
    Object? destinationLongitude = null,
    Object? preference = null,
    Object? profile = null,
    Object? excludePoints = null,
  }) {
    return _then(
      RouteRequestKey.normalized(
        originLatitude: null == originLatitude
            ? _self.originLatitude
            : originLatitude // ignore: cast_nullable_to_non_nullable
                  as String,
        originLongitude: null == originLongitude
            ? _self.originLongitude
            : originLongitude // ignore: cast_nullable_to_non_nullable
                  as String,
        destinationLatitude: null == destinationLatitude
            ? _self.destinationLatitude
            : destinationLatitude // ignore: cast_nullable_to_non_nullable
                  as String,
        destinationLongitude: null == destinationLongitude
            ? _self.destinationLongitude
            : destinationLongitude // ignore: cast_nullable_to_non_nullable
                  as String,
        preference: null == preference
            ? _self.preference
            : preference // ignore: cast_nullable_to_non_nullable
                  as RoutePreference,
        profile: null == profile
            ? _self.profile
            : profile // ignore: cast_nullable_to_non_nullable
                  as RouteProfile,
        excludePoints: null == excludePoints
            ? _self.excludePoints
            : excludePoints // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _RouteRequestKey implements RouteRequestKey {
  const _RouteRequestKey({
    required this.originLatitude,
    required this.originLongitude,
    required this.destinationLatitude,
    required this.destinationLongitude,
    required this.preference,
    required this.profile,
    required this.excludePoints,
  });

  @override
  final String originLatitude;
  @override
  final String originLongitude;
  @override
  final String destinationLatitude;
  @override
  final String destinationLongitude;
  @override
  final RoutePreference preference;
  @override
  final RouteProfile profile;
  @override
  final String excludePoints;

  /// Create a copy of RouteRequestKey
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RouteRequestKeyCopyWith<_RouteRequestKey> get copyWith =>
      __$RouteRequestKeyCopyWithImpl<_RouteRequestKey>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RouteRequestKey &&
            (identical(other.originLatitude, originLatitude) ||
                other.originLatitude == originLatitude) &&
            (identical(other.originLongitude, originLongitude) ||
                other.originLongitude == originLongitude) &&
            (identical(other.destinationLatitude, destinationLatitude) ||
                other.destinationLatitude == destinationLatitude) &&
            (identical(other.destinationLongitude, destinationLongitude) ||
                other.destinationLongitude == destinationLongitude) &&
            (identical(other.preference, preference) ||
                other.preference == preference) &&
            (identical(other.profile, profile) || other.profile == profile) &&
            (identical(other.excludePoints, excludePoints) ||
                other.excludePoints == excludePoints));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      originLatitude,
      originLongitude,
      destinationLatitude,
      destinationLongitude,
      preference,
      profile,
      excludePoints,
    );
  }

  @override
  String toString() {
    return 'RouteRequestKey.normalized(originLatitude: $originLatitude, originLongitude: $originLongitude, destinationLatitude: $destinationLatitude, destinationLongitude: $destinationLongitude, preference: $preference, profile: $profile, excludePoints: $excludePoints)';
  }
}

/// @nodoc
abstract mixin class _$RouteRequestKeyCopyWith<$Res>
    implements $RouteRequestKeyCopyWith<$Res> {
  factory _$RouteRequestKeyCopyWith(
    _RouteRequestKey value,
    $Res Function(_RouteRequestKey) _then,
  ) = __$RouteRequestKeyCopyWithImpl;
  @override
  @useResult
  $Res call({
    String originLatitude,
    String originLongitude,
    String destinationLatitude,
    String destinationLongitude,
    RoutePreference preference,
    RouteProfile profile,
    String excludePoints,
  });
}

/// @nodoc
class __$RouteRequestKeyCopyWithImpl<$Res>
    implements _$RouteRequestKeyCopyWith<$Res> {
  __$RouteRequestKeyCopyWithImpl(this._self, this._then);

  final _RouteRequestKey _self;
  final $Res Function(_RouteRequestKey) _then;

  /// Create a copy of RouteRequestKey
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? originLatitude = null,
    Object? originLongitude = null,
    Object? destinationLatitude = null,
    Object? destinationLongitude = null,
    Object? preference = null,
    Object? profile = null,
    Object? excludePoints = null,
  }) {
    return _then(
      _RouteRequestKey(
        originLatitude: null == originLatitude
            ? _self.originLatitude
            : originLatitude // ignore: cast_nullable_to_non_nullable
                  as String,
        originLongitude: null == originLongitude
            ? _self.originLongitude
            : originLongitude // ignore: cast_nullable_to_non_nullable
                  as String,
        destinationLatitude: null == destinationLatitude
            ? _self.destinationLatitude
            : destinationLatitude // ignore: cast_nullable_to_non_nullable
                  as String,
        destinationLongitude: null == destinationLongitude
            ? _self.destinationLongitude
            : destinationLongitude // ignore: cast_nullable_to_non_nullable
                  as String,
        preference: null == preference
            ? _self.preference
            : preference // ignore: cast_nullable_to_non_nullable
                  as RoutePreference,
        profile: null == profile
            ? _self.profile
            : profile // ignore: cast_nullable_to_non_nullable
                  as RouteProfile,
        excludePoints: null == excludePoints
            ? _self.excludePoints
            : excludePoints // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
