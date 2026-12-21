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
  const LiveMapReady(this.currentLat, this.currentLng);

  final double currentLat;
  final double currentLng;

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
            (identical(other.currentLat, currentLat) ||
                other.currentLat == currentLat) &&
            (identical(other.currentLng, currentLng) ||
                other.currentLng == currentLng));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, currentLat, currentLng);
  }

  @override
  String toString() {
    return 'LiveMapState.ready(currentLat: $currentLat, currentLng: $currentLng)';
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
  $Res call({double currentLat, double currentLng});
}

/// @nodoc
class _$LiveMapReadyCopyWithImpl<$Res> implements $LiveMapReadyCopyWith<$Res> {
  _$LiveMapReadyCopyWithImpl(this._self, this._then);

  final LiveMapReady _self;
  final $Res Function(LiveMapReady) _then;

  /// Create a copy of LiveMapState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? currentLat = null, Object? currentLng = null}) {
    return _then(
      LiveMapReady(
        null == currentLat
            ? _self.currentLat
            : currentLat // ignore: cast_nullable_to_non_nullable
                  as double,
        null == currentLng
            ? _self.currentLng
            : currentLng // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}
