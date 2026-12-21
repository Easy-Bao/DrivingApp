// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'saved_place.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SavedPlace {
  String get id;
  String get label;
  String get iconName;
  String? get savedAddress;
  double? get latitude;
  double? get longitude;
  bool get isDefault;

  /// Create a copy of SavedPlace
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SavedPlaceCopyWith<SavedPlace> get copyWith =>
      _$SavedPlaceCopyWithImpl<SavedPlace>(this as SavedPlace, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as SavedPlace;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SavedPlace &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.label, _this.label) ||
                other.label == _this.label) &&
            (identical(other.iconName, _this.iconName) ||
                other.iconName == _this.iconName) &&
            (identical(other.savedAddress, _this.savedAddress) ||
                other.savedAddress == _this.savedAddress) &&
            (identical(other.latitude, _this.latitude) ||
                other.latitude == _this.latitude) &&
            (identical(other.longitude, _this.longitude) ||
                other.longitude == _this.longitude) &&
            (identical(other.isDefault, _this.isDefault) ||
                other.isDefault == _this.isDefault));
  }

  @override
  int get hashCode {
    final _this = this as SavedPlace;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.label,
      _this.iconName,
      _this.savedAddress,
      _this.latitude,
      _this.longitude,
      _this.isDefault,
    );
  }

  @override
  String toString() {
    final _this = this as SavedPlace;
    return 'SavedPlace(id: ${_this.id}, label: ${_this.label}, iconName: ${_this.iconName}, savedAddress: ${_this.savedAddress}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, isDefault: ${_this.isDefault})';
  }
}

/// @nodoc
abstract mixin class $SavedPlaceCopyWith<$Res> {
  factory $SavedPlaceCopyWith(
    SavedPlace value,
    $Res Function(SavedPlace) _then,
  ) = _$SavedPlaceCopyWithImpl;
  @useResult
  $Res call({
    String id,
    String label,
    String iconName,
    String? savedAddress,
    double? latitude,
    double? longitude,
    bool isDefault,
  });
}

/// @nodoc
class _$SavedPlaceCopyWithImpl<$Res> implements $SavedPlaceCopyWith<$Res> {
  _$SavedPlaceCopyWithImpl(this._self, this._then);

  final SavedPlace _self;
  final $Res Function(SavedPlace) _then;

  /// Create a copy of SavedPlace
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? label = null,
    Object? iconName = null,
    Object? savedAddress = freezed,
    Object? latitude = freezed,
    Object? longitude = freezed,
    Object? isDefault = null,
  }) {
    return _then(
      SavedPlace(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        label: null == label
            ? _self.label
            : label // ignore: cast_nullable_to_non_nullable
                  as String,
        iconName: null == iconName
            ? _self.iconName
            : iconName // ignore: cast_nullable_to_non_nullable
                  as String,
        savedAddress: freezed == savedAddress
            ? _self.savedAddress
            : savedAddress // ignore: cast_nullable_to_non_nullable
                  as String?,
        latitude: freezed == latitude
            ? _self.latitude
            : latitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        longitude: freezed == longitude
            ? _self.longitude
            : longitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        isDefault: null == isDefault
            ? _self.isDefault
            : isDefault // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class _SavedPlace extends SavedPlace {
  const _SavedPlace({
    this.id = '',
    required this.label,
    required this.iconName,
    this.savedAddress,
    this.latitude,
    this.longitude,
    this.isDefault = false,
  }) : super._();

  @override
  @JsonKey()
  final String id;
  @override
  final String label;
  @override
  final String iconName;
  @override
  final String? savedAddress;
  @override
  final double? latitude;
  @override
  final double? longitude;
  @override
  @JsonKey()
  final bool isDefault;

  /// Create a copy of SavedPlace
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$SavedPlaceCopyWith<_SavedPlace> get copyWith =>
      __$SavedPlaceCopyWithImpl<_SavedPlace>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _SavedPlace &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.label, label) || other.label == label) &&
            (identical(other.iconName, iconName) ||
                other.iconName == iconName) &&
            (identical(other.savedAddress, savedAddress) ||
                other.savedAddress == savedAddress) &&
            (identical(other.latitude, latitude) ||
                other.latitude == latitude) &&
            (identical(other.longitude, longitude) ||
                other.longitude == longitude) &&
            (identical(other.isDefault, isDefault) ||
                other.isDefault == isDefault));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      label,
      iconName,
      savedAddress,
      latitude,
      longitude,
      isDefault,
    );
  }

  @override
  String toString() {
    return 'SavedPlace(id: $id, label: $label, iconName: $iconName, savedAddress: $savedAddress, latitude: $latitude, longitude: $longitude, isDefault: $isDefault)';
  }
}

/// @nodoc
abstract mixin class _$SavedPlaceCopyWith<$Res>
    implements $SavedPlaceCopyWith<$Res> {
  factory _$SavedPlaceCopyWith(
    _SavedPlace value,
    $Res Function(_SavedPlace) _then,
  ) = __$SavedPlaceCopyWithImpl;
  @override
  @useResult
  $Res call({
    String id,
    String label,
    String iconName,
    String? savedAddress,
    double? latitude,
    double? longitude,
    bool isDefault,
  });
}

/// @nodoc
class __$SavedPlaceCopyWithImpl<$Res> implements _$SavedPlaceCopyWith<$Res> {
  __$SavedPlaceCopyWithImpl(this._self, this._then);

  final _SavedPlace _self;
  final $Res Function(_SavedPlace) _then;

  /// Create a copy of SavedPlace
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? label = null,
    Object? iconName = null,
    Object? savedAddress = freezed,
    Object? latitude = freezed,
    Object? longitude = freezed,
    Object? isDefault = null,
  }) {
    return _then(
      _SavedPlace(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        label: null == label
            ? _self.label
            : label // ignore: cast_nullable_to_non_nullable
                  as String,
        iconName: null == iconName
            ? _self.iconName
            : iconName // ignore: cast_nullable_to_non_nullable
                  as String,
        savedAddress: freezed == savedAddress
            ? _self.savedAddress
            : savedAddress // ignore: cast_nullable_to_non_nullable
                  as String?,
        latitude: freezed == latitude
            ? _self.latitude
            : latitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        longitude: freezed == longitude
            ? _self.longitude
            : longitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        isDefault: null == isDefault
            ? _self.isDefault
            : isDefault // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
