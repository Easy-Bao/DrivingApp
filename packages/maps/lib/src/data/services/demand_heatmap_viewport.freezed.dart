// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'demand_heatmap_viewport.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HeatmapTile {
  int get latitudeIndex;
  int get longitudeIndex;

  /// Create a copy of _HeatmapTile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$HeatmapTileCopyWith<_HeatmapTile> get copyWith =>
      __$HeatmapTileCopyWithImpl<_HeatmapTile>(
        this as _HeatmapTile,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as _HeatmapTile;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _HeatmapTile &&
            (identical(other.latitudeIndex, _this.latitudeIndex) ||
                other.latitudeIndex == _this.latitudeIndex) &&
            (identical(other.longitudeIndex, _this.longitudeIndex) ||
                other.longitudeIndex == _this.longitudeIndex));
  }

  @override
  int get hashCode {
    final _this = this as _HeatmapTile;
    return Object.hash(runtimeType, _this.latitudeIndex, _this.longitudeIndex);
  }

  @override
  String toString() {
    final _this = this as _HeatmapTile;
    return '_HeatmapTile(latitudeIndex: ${_this.latitudeIndex}, longitudeIndex: ${_this.longitudeIndex})';
  }
}

/// @nodoc
abstract mixin class _$HeatmapTileCopyWith<$Res> {
  factory _$HeatmapTileCopyWith(
    _HeatmapTile value,
    $Res Function(_HeatmapTile) _then,
  ) = __$HeatmapTileCopyWithImpl;
  @useResult
  $Res call({int latitudeIndex, int longitudeIndex});
}

/// @nodoc
class __$HeatmapTileCopyWithImpl<$Res> implements _$HeatmapTileCopyWith<$Res> {
  __$HeatmapTileCopyWithImpl(this._self, this._then);

  final _HeatmapTile _self;
  final $Res Function(_HeatmapTile) _then;

  /// Create a copy of _HeatmapTile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? latitudeIndex = null, Object? longitudeIndex = null}) {
    return _then(
      _HeatmapTile(
        null == latitudeIndex
            ? _self.latitudeIndex
            : latitudeIndex // ignore: cast_nullable_to_non_nullable
                  as int,
        null == longitudeIndex
            ? _self.longitudeIndex
            : longitudeIndex // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class __HeatmapTile extends _HeatmapTile {
  const __HeatmapTile(this.latitudeIndex, this.longitudeIndex) : super._();

  @override
  final int latitudeIndex;
  @override
  final int longitudeIndex;

  /// Create a copy of _HeatmapTile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$_HeatmapTileCopyWith<__HeatmapTile> get copyWith =>
      __$_HeatmapTileCopyWithImpl<__HeatmapTile>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is __HeatmapTile &&
            (identical(other.latitudeIndex, latitudeIndex) ||
                other.latitudeIndex == latitudeIndex) &&
            (identical(other.longitudeIndex, longitudeIndex) ||
                other.longitudeIndex == longitudeIndex));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, latitudeIndex, longitudeIndex);
  }

  @override
  String toString() {
    return '_HeatmapTile(latitudeIndex: $latitudeIndex, longitudeIndex: $longitudeIndex)';
  }
}

/// @nodoc
abstract mixin class _$_HeatmapTileCopyWith<$Res>
    implements _$HeatmapTileCopyWith<$Res> {
  factory _$_HeatmapTileCopyWith(
    __HeatmapTile value,
    $Res Function(__HeatmapTile) _then,
  ) = __$_HeatmapTileCopyWithImpl;
  @override
  @useResult
  $Res call({int latitudeIndex, int longitudeIndex});
}

/// @nodoc
class __$_HeatmapTileCopyWithImpl<$Res>
    implements _$_HeatmapTileCopyWith<$Res> {
  __$_HeatmapTileCopyWithImpl(this._self, this._then);

  final __HeatmapTile _self;
  final $Res Function(__HeatmapTile) _then;

  /// Create a copy of _HeatmapTile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? latitudeIndex = null, Object? longitudeIndex = null}) {
    return _then(
      __HeatmapTile(
        null == latitudeIndex
            ? _self.latitudeIndex
            : latitudeIndex // ignore: cast_nullable_to_non_nullable
                  as int,
        null == longitudeIndex
            ? _self.longitudeIndex
            : longitudeIndex // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}
