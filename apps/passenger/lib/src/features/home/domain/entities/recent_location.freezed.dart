// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recent_location.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RecentLocation {
  String get title;
  String get subtitle;
  double get latitude;
  double get longitude;

  /// Create a copy of RecentLocation
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RecentLocationCopyWith<RecentLocation> get copyWith =>
      _$RecentLocationCopyWithImpl<RecentLocation>(
        this as RecentLocation,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as RecentLocation;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RecentLocation &&
            (identical(other.title, _this.title) ||
                other.title == _this.title) &&
            (identical(other.subtitle, _this.subtitle) ||
                other.subtitle == _this.subtitle) &&
            (identical(other.latitude, _this.latitude) ||
                other.latitude == _this.latitude) &&
            (identical(other.longitude, _this.longitude) ||
                other.longitude == _this.longitude));
  }

  @override
  int get hashCode {
    final _this = this as RecentLocation;
    return Object.hash(
      runtimeType,
      _this.title,
      _this.subtitle,
      _this.latitude,
      _this.longitude,
    );
  }

  @override
  String toString() {
    final _this = this as RecentLocation;
    return 'RecentLocation(title: ${_this.title}, subtitle: ${_this.subtitle}, latitude: ${_this.latitude}, longitude: ${_this.longitude})';
  }
}

/// @nodoc
abstract mixin class $RecentLocationCopyWith<$Res> {
  factory $RecentLocationCopyWith(
    RecentLocation value,
    $Res Function(RecentLocation) _then,
  ) = _$RecentLocationCopyWithImpl;
  @useResult
  $Res call({String title, String subtitle, double latitude, double longitude});
}

/// @nodoc
class _$RecentLocationCopyWithImpl<$Res>
    implements $RecentLocationCopyWith<$Res> {
  _$RecentLocationCopyWithImpl(this._self, this._then);

  final RecentLocation _self;
  final $Res Function(RecentLocation) _then;

  /// Create a copy of RecentLocation
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? title = null,
    Object? subtitle = null,
    Object? latitude = null,
    Object? longitude = null,
  }) {
    return _then(
      RecentLocation(
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        subtitle: null == subtitle
            ? _self.subtitle
            : subtitle // ignore: cast_nullable_to_non_nullable
                  as String,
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

class _RecentLocation implements RecentLocation {
  const _RecentLocation({
    required this.title,
    required this.subtitle,
    required this.latitude,
    required this.longitude,
  });

  @override
  final String title;
  @override
  final String subtitle;
  @override
  final double latitude;
  @override
  final double longitude;

  /// Create a copy of RecentLocation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RecentLocationCopyWith<_RecentLocation> get copyWith =>
      __$RecentLocationCopyWithImpl<_RecentLocation>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RecentLocation &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.subtitle, subtitle) ||
                other.subtitle == subtitle) &&
            (identical(other.latitude, latitude) ||
                other.latitude == latitude) &&
            (identical(other.longitude, longitude) ||
                other.longitude == longitude));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, title, subtitle, latitude, longitude);
  }

  @override
  String toString() {
    return 'RecentLocation(title: $title, subtitle: $subtitle, latitude: $latitude, longitude: $longitude)';
  }
}

/// @nodoc
abstract mixin class _$RecentLocationCopyWith<$Res>
    implements $RecentLocationCopyWith<$Res> {
  factory _$RecentLocationCopyWith(
    _RecentLocation value,
    $Res Function(_RecentLocation) _then,
  ) = __$RecentLocationCopyWithImpl;
  @override
  @useResult
  $Res call({String title, String subtitle, double latitude, double longitude});
}

/// @nodoc
class __$RecentLocationCopyWithImpl<$Res>
    implements _$RecentLocationCopyWith<$Res> {
  __$RecentLocationCopyWithImpl(this._self, this._then);

  final _RecentLocation _self;
  final $Res Function(_RecentLocation) _then;

  /// Create a copy of RecentLocation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? title = null,
    Object? subtitle = null,
    Object? latitude = null,
    Object? longitude = null,
  }) {
    return _then(
      _RecentLocation(
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        subtitle: null == subtitle
            ? _self.subtitle
            : subtitle // ignore: cast_nullable_to_non_nullable
                  as String,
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
