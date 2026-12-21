// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'avatar_image.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AvatarImage {
  Uint8List get bytes;
  int get version;

  /// Create a copy of AvatarImage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AvatarImageCopyWith<AvatarImage> get copyWith =>
      _$AvatarImageCopyWithImpl<AvatarImage>(this as AvatarImage, _$identity);

  @override
  String toString() {
    final _this = this as AvatarImage;
    return 'AvatarImage(bytes: ${_this.bytes}, version: ${_this.version})';
  }
}

/// @nodoc
abstract mixin class $AvatarImageCopyWith<$Res> {
  factory $AvatarImageCopyWith(
    AvatarImage value,
    $Res Function(AvatarImage) _then,
  ) = _$AvatarImageCopyWithImpl;
  @useResult
  $Res call({Uint8List bytes, int version});
}

/// @nodoc
class _$AvatarImageCopyWithImpl<$Res> implements $AvatarImageCopyWith<$Res> {
  _$AvatarImageCopyWithImpl(this._self, this._then);

  final AvatarImage _self;
  final $Res Function(AvatarImage) _then;

  /// Create a copy of AvatarImage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? bytes = null, Object? version = null}) {
    return _then(
      AvatarImage(
        null == bytes
            ? _self.bytes
            : bytes // ignore: cast_nullable_to_non_nullable
                  as Uint8List,
        version: null == version
            ? _self.version
            : version // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class _AvatarImage extends AvatarImage {
  const _AvatarImage(this.bytes, {required this.version}) : super._();

  @override
  final Uint8List bytes;
  @override
  final int version;

  /// Create a copy of AvatarImage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$AvatarImageCopyWith<_AvatarImage> get copyWith =>
      __$AvatarImageCopyWithImpl<_AvatarImage>(this, _$identity);

  @override
  String toString() {
    return 'AvatarImage(bytes: $bytes, version: $version)';
  }
}

/// @nodoc
abstract mixin class _$AvatarImageCopyWith<$Res>
    implements $AvatarImageCopyWith<$Res> {
  factory _$AvatarImageCopyWith(
    _AvatarImage value,
    $Res Function(_AvatarImage) _then,
  ) = __$AvatarImageCopyWithImpl;
  @override
  @useResult
  $Res call({Uint8List bytes, int version});
}

/// @nodoc
class __$AvatarImageCopyWithImpl<$Res> implements _$AvatarImageCopyWith<$Res> {
  __$AvatarImageCopyWithImpl(this._self, this._then);

  final _AvatarImage _self;
  final $Res Function(_AvatarImage) _then;

  /// Create a copy of AvatarImage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? bytes = null, Object? version = null}) {
    return _then(
      _AvatarImage(
        null == bytes
            ? _self.bytes
            : bytes // ignore: cast_nullable_to_non_nullable
                  as Uint8List,
        version: null == version
            ? _self.version
            : version // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}
