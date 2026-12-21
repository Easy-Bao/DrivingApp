// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'saved_place_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SavedPlaceDto {
  @JsonKey(fromJson: _trimmedText, toJson: _nullIfEmpty)
  String get id;
  @JsonKey(fromJson: _label)
  String get label;
  @JsonKey(fromJson: _iconName)
  String get iconName;
  @JsonKey(fromJson: _nullableText)
  String? get savedAddress;
  @JsonKey(fromJson: SafeParse.toNullableDouble)
  double? get latitude;
  @JsonKey(fromJson: SafeParse.toNullableDouble)
  double? get longitude;
  @JsonKey(readValue: _readIsDefault, fromJson: _parseBoolean)
  bool get isDefault;

  /// Create a copy of SavedPlaceDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SavedPlaceDtoCopyWith<SavedPlaceDto> get copyWith =>
      _$SavedPlaceDtoCopyWithImpl<SavedPlaceDto>(
        this as SavedPlaceDto,
        _$identity,
      );

  /// Serializes this SavedPlaceDto to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as SavedPlaceDto;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SavedPlaceDto &&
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

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as SavedPlaceDto;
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
    final _this = this as SavedPlaceDto;
    return 'SavedPlaceDto(id: ${_this.id}, label: ${_this.label}, iconName: ${_this.iconName}, savedAddress: ${_this.savedAddress}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, isDefault: ${_this.isDefault})';
  }
}

/// @nodoc
abstract mixin class $SavedPlaceDtoCopyWith<$Res> {
  factory $SavedPlaceDtoCopyWith(
    SavedPlaceDto value,
    $Res Function(SavedPlaceDto) _then,
  ) = _$SavedPlaceDtoCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(fromJson: _trimmedText, toJson: _nullIfEmpty) String id,
    @JsonKey(fromJson: _label) String label,
    @JsonKey(fromJson: _iconName) String iconName,
    @JsonKey(fromJson: _nullableText) String? savedAddress,
    @JsonKey(fromJson: SafeParse.toNullableDouble) double? latitude,
    @JsonKey(fromJson: SafeParse.toNullableDouble) double? longitude,
    @JsonKey(readValue: _readIsDefault, fromJson: _parseBoolean) bool isDefault,
  });
}

/// @nodoc
class _$SavedPlaceDtoCopyWithImpl<$Res>
    implements $SavedPlaceDtoCopyWith<$Res> {
  _$SavedPlaceDtoCopyWithImpl(this._self, this._then);

  final SavedPlaceDto _self;
  final $Res Function(SavedPlaceDto) _then;

  /// Create a copy of SavedPlaceDto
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
      SavedPlaceDto(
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

@JsonSerializable(createToJson: true, includeIfNull: false)
class _SavedPlaceDto extends SavedPlaceDto {
  const _SavedPlaceDto({
    @JsonKey(fromJson: _trimmedText, toJson: _nullIfEmpty) this.id = '',
    @JsonKey(fromJson: _label) required this.label,
    @JsonKey(fromJson: _iconName) required this.iconName,
    @JsonKey(fromJson: _nullableText) this.savedAddress,
    @JsonKey(fromJson: SafeParse.toNullableDouble) this.latitude,
    @JsonKey(fromJson: SafeParse.toNullableDouble) this.longitude,
    @JsonKey(readValue: _readIsDefault, fromJson: _parseBoolean)
    this.isDefault = false,
  }) : super._();
  factory _SavedPlaceDto.fromJson(Map<String, dynamic> json) =>
      _$SavedPlaceDtoFromJson(json);

  @override
  @JsonKey(fromJson: _trimmedText, toJson: _nullIfEmpty)
  final String id;
  @override
  @JsonKey(fromJson: _label)
  final String label;
  @override
  @JsonKey(fromJson: _iconName)
  final String iconName;
  @override
  @JsonKey(fromJson: _nullableText)
  final String? savedAddress;
  @override
  @JsonKey(fromJson: SafeParse.toNullableDouble)
  final double? latitude;
  @override
  @JsonKey(fromJson: SafeParse.toNullableDouble)
  final double? longitude;
  @override
  @JsonKey(readValue: _readIsDefault, fromJson: _parseBoolean)
  final bool isDefault;

  /// Create a copy of SavedPlaceDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$SavedPlaceDtoCopyWith<_SavedPlaceDto> get copyWith =>
      __$SavedPlaceDtoCopyWithImpl<_SavedPlaceDto>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$SavedPlaceDtoToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _SavedPlaceDto &&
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

  @JsonKey(includeFromJson: false, includeToJson: false)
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
    return 'SavedPlaceDto(id: $id, label: $label, iconName: $iconName, savedAddress: $savedAddress, latitude: $latitude, longitude: $longitude, isDefault: $isDefault)';
  }
}

/// @nodoc
abstract mixin class _$SavedPlaceDtoCopyWith<$Res>
    implements $SavedPlaceDtoCopyWith<$Res> {
  factory _$SavedPlaceDtoCopyWith(
    _SavedPlaceDto value,
    $Res Function(_SavedPlaceDto) _then,
  ) = __$SavedPlaceDtoCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(fromJson: _trimmedText, toJson: _nullIfEmpty) String id,
    @JsonKey(fromJson: _label) String label,
    @JsonKey(fromJson: _iconName) String iconName,
    @JsonKey(fromJson: _nullableText) String? savedAddress,
    @JsonKey(fromJson: SafeParse.toNullableDouble) double? latitude,
    @JsonKey(fromJson: SafeParse.toNullableDouble) double? longitude,
    @JsonKey(readValue: _readIsDefault, fromJson: _parseBoolean) bool isDefault,
  });
}

/// @nodoc
class __$SavedPlaceDtoCopyWithImpl<$Res>
    implements _$SavedPlaceDtoCopyWith<$Res> {
  __$SavedPlaceDtoCopyWithImpl(this._self, this._then);

  final _SavedPlaceDto _self;
  final $Res Function(_SavedPlaceDto) _then;

  /// Create a copy of SavedPlaceDto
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
      _SavedPlaceDto(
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
