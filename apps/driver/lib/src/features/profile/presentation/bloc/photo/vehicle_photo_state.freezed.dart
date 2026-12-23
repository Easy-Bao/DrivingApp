// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'vehicle_photo_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$VehiclePhotoState {
  Uint8List? get photo;
  bool get isNeeded;

  /// Create a copy of VehiclePhotoState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VehiclePhotoStateCopyWith<VehiclePhotoState> get copyWith =>
      _$VehiclePhotoStateCopyWithImpl<VehiclePhotoState>(
        this as VehiclePhotoState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as VehiclePhotoState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VehiclePhotoState &&
            const DeepCollectionEquality().equals(other.photo, _this.photo) &&
            (identical(other.isNeeded, _this.isNeeded) ||
                other.isNeeded == _this.isNeeded));
  }

  @override
  int get hashCode {
    final _this = this as VehiclePhotoState;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.photo),
      _this.isNeeded,
    );
  }

  @override
  String toString() {
    final _this = this as VehiclePhotoState;
    return 'VehiclePhotoState(photo: ${_this.photo}, isNeeded: ${_this.isNeeded})';
  }
}

/// @nodoc
abstract mixin class $VehiclePhotoStateCopyWith<$Res> {
  factory $VehiclePhotoStateCopyWith(
    VehiclePhotoState value,
    $Res Function(VehiclePhotoState) _then,
  ) = _$VehiclePhotoStateCopyWithImpl;
  @useResult
  $Res call({Uint8List? photo, bool isNeeded});
}

/// @nodoc
class _$VehiclePhotoStateCopyWithImpl<$Res>
    implements $VehiclePhotoStateCopyWith<$Res> {
  _$VehiclePhotoStateCopyWithImpl(this._self, this._then);

  final VehiclePhotoState _self;
  final $Res Function(VehiclePhotoState) _then;

  /// Create a copy of VehiclePhotoState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? photo = freezed, Object? isNeeded = null}) {
    return _then(
      VehiclePhotoState(
        photo: freezed == photo
            ? _self.photo
            : photo // ignore: cast_nullable_to_non_nullable
                  as Uint8List?,
        isNeeded: null == isNeeded
            ? _self.isNeeded
            : isNeeded // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class _VehiclePhotoState implements VehiclePhotoState {
  const _VehiclePhotoState({this.photo, this.isNeeded = false});

  @override
  final Uint8List? photo;
  @override
  @JsonKey()
  final bool isNeeded;

  /// Create a copy of VehiclePhotoState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$VehiclePhotoStateCopyWith<_VehiclePhotoState> get copyWith =>
      __$VehiclePhotoStateCopyWithImpl<_VehiclePhotoState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _VehiclePhotoState &&
            const DeepCollectionEquality().equals(other.photo, photo) &&
            (identical(other.isNeeded, isNeeded) ||
                other.isNeeded == isNeeded));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(photo),
      isNeeded,
    );
  }

  @override
  String toString() {
    return 'VehiclePhotoState(photo: $photo, isNeeded: $isNeeded)';
  }
}

/// @nodoc
abstract mixin class _$VehiclePhotoStateCopyWith<$Res>
    implements $VehiclePhotoStateCopyWith<$Res> {
  factory _$VehiclePhotoStateCopyWith(
    _VehiclePhotoState value,
    $Res Function(_VehiclePhotoState) _then,
  ) = __$VehiclePhotoStateCopyWithImpl;
  @override
  @useResult
  $Res call({Uint8List? photo, bool isNeeded});
}

/// @nodoc
class __$VehiclePhotoStateCopyWithImpl<$Res>
    implements _$VehiclePhotoStateCopyWith<$Res> {
  __$VehiclePhotoStateCopyWithImpl(this._self, this._then);

  final _VehiclePhotoState _self;
  final $Res Function(_VehiclePhotoState) _then;

  /// Create a copy of VehiclePhotoState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? photo = freezed, Object? isNeeded = null}) {
    return _then(
      _VehiclePhotoState(
        photo: freezed == photo
            ? _self.photo
            : photo // ignore: cast_nullable_to_non_nullable
                  as Uint8List?,
        isNeeded: null == isNeeded
            ? _self.isNeeded
            : isNeeded // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
