// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Profile {
  @JsonKey(readValue: _readId)
  String? get id;
  @JsonKey(readValue: _readUserId)
  String? get userId;
  @JsonKey(readValue: _readRole)
  String? get role;
  @JsonKey(readValue: _readName)
  String get name;
  @JsonKey(readValue: _readPhone)
  String get phone;
  @JsonKey(readValue: _readEmail)
  String get email;
  @JsonKey(readValue: _readAddress)
  String get address;
  @JsonKey(readValue: _readGender)
  String get gender;
  @JsonKey(readValue: _readAvatarPath)
  String get avatarPath;
  @JsonKey(readValue: _readAvatarUrl)
  String get avatarUrl;
  @JsonKey(includeFromJson: false)
  AvatarImage? get avatar;
  @JsonKey(readValue: _readVehicleType)
  String get vehicleType;
  @JsonKey(readValue: _readPlateNumber)
  String get plateNumber;
  @JsonKey(readValue: _readRating)
  double? get rating;
  @JsonKey(readValue: _readIsOnline)
  bool? get isOnline;

  /// Create a copy of Profile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ProfileCopyWith<Profile> get copyWith =>
      _$ProfileCopyWithImpl<Profile>(this as Profile, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as Profile;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Profile &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.userId, _this.userId) ||
                other.userId == _this.userId) &&
            (identical(other.role, _this.role) || other.role == _this.role) &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.phone, _this.phone) ||
                other.phone == _this.phone) &&
            (identical(other.email, _this.email) ||
                other.email == _this.email) &&
            (identical(other.address, _this.address) ||
                other.address == _this.address) &&
            (identical(other.gender, _this.gender) ||
                other.gender == _this.gender) &&
            (identical(other.avatarPath, _this.avatarPath) ||
                other.avatarPath == _this.avatarPath) &&
            (identical(other.avatarUrl, _this.avatarUrl) ||
                other.avatarUrl == _this.avatarUrl) &&
            (identical(other.avatar, _this.avatar) ||
                other.avatar == _this.avatar) &&
            (identical(other.vehicleType, _this.vehicleType) ||
                other.vehicleType == _this.vehicleType) &&
            (identical(other.plateNumber, _this.plateNumber) ||
                other.plateNumber == _this.plateNumber) &&
            (identical(other.rating, _this.rating) ||
                other.rating == _this.rating) &&
            (identical(other.isOnline, _this.isOnline) ||
                other.isOnline == _this.isOnline));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Profile;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.userId,
      _this.role,
      _this.name,
      _this.phone,
      _this.email,
      _this.address,
      _this.gender,
      _this.avatarPath,
      _this.avatarUrl,
      _this.avatar,
      _this.vehicleType,
      _this.plateNumber,
      _this.rating,
      _this.isOnline,
    );
  }

  @override
  String toString() {
    final _this = this as Profile;
    return 'Profile(id: ${_this.id}, userId: ${_this.userId}, role: ${_this.role}, name: ${_this.name}, phone: ${_this.phone}, email: ${_this.email}, address: ${_this.address}, gender: ${_this.gender}, avatarPath: ${_this.avatarPath}, avatarUrl: ${_this.avatarUrl}, avatar: ${_this.avatar}, vehicleType: ${_this.vehicleType}, plateNumber: ${_this.plateNumber}, rating: ${_this.rating}, isOnline: ${_this.isOnline})';
  }
}

/// @nodoc
abstract mixin class $ProfileCopyWith<$Res> {
  factory $ProfileCopyWith(Profile value, $Res Function(Profile) _then) =
      _$ProfileCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(readValue: _readId) String? id,
    @JsonKey(readValue: _readUserId) String? userId,
    @JsonKey(readValue: _readRole) String? role,
    @JsonKey(readValue: _readName) String name,
    @JsonKey(readValue: _readPhone) String phone,
    @JsonKey(readValue: _readEmail) String email,
    @JsonKey(readValue: _readAddress) String address,
    @JsonKey(readValue: _readGender) String gender,
    @JsonKey(readValue: _readAvatarPath) String avatarPath,
    @JsonKey(readValue: _readAvatarUrl) String avatarUrl,
    @JsonKey(includeFromJson: false) AvatarImage? avatar,
    @JsonKey(readValue: _readVehicleType) String vehicleType,
    @JsonKey(readValue: _readPlateNumber) String plateNumber,
    @JsonKey(readValue: _readRating) double? rating,
    @JsonKey(readValue: _readIsOnline) bool? isOnline,
  });

  $AvatarImageCopyWith<$Res>? get avatar;
}

/// @nodoc
class _$ProfileCopyWithImpl<$Res> implements $ProfileCopyWith<$Res> {
  _$ProfileCopyWithImpl(this._self, this._then);

  final Profile _self;
  final $Res Function(Profile) _then;

  /// Create a copy of Profile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = freezed,
    Object? userId = freezed,
    Object? role = freezed,
    Object? name = null,
    Object? phone = null,
    Object? email = null,
    Object? address = null,
    Object? gender = null,
    Object? avatarPath = null,
    Object? avatarUrl = null,
    Object? avatar = freezed,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? rating = freezed,
    Object? isOnline = freezed,
  }) {
    return _then(
      Profile(
        id: freezed == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String?,
        userId: freezed == userId
            ? _self.userId
            : userId // ignore: cast_nullable_to_non_nullable
                  as String?,
        role: freezed == role
            ? _self.role
            : role // ignore: cast_nullable_to_non_nullable
                  as String?,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: null == phone
            ? _self.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String,
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        address: null == address
            ? _self.address
            : address // ignore: cast_nullable_to_non_nullable
                  as String,
        gender: null == gender
            ? _self.gender
            : gender // ignore: cast_nullable_to_non_nullable
                  as String,
        avatarPath: null == avatarPath
            ? _self.avatarPath
            : avatarPath // ignore: cast_nullable_to_non_nullable
                  as String,
        avatarUrl: null == avatarUrl
            ? _self.avatarUrl
            : avatarUrl // ignore: cast_nullable_to_non_nullable
                  as String,
        avatar: freezed == avatar
            ? _self.avatar
            : avatar // ignore: cast_nullable_to_non_nullable
                  as AvatarImage?,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        plateNumber: null == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        rating: freezed == rating
            ? _self.rating
            : rating // ignore: cast_nullable_to_non_nullable
                  as double?,
        isOnline: freezed == isOnline
            ? _self.isOnline
            : isOnline // ignore: cast_nullable_to_non_nullable
                  as bool?,
      ),
    );
  }

  /// Create a copy of Profile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $AvatarImageCopyWith<$Res>? get avatar {
    if (_self.avatar == null) {
      return null;
    }

    return $AvatarImageCopyWith<$Res>(_self.avatar!, (value) {
      return _then(_self.copyWith(avatar: value));
    });
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _Profile implements Profile {
  const _Profile({
    @JsonKey(readValue: _readId) this.id,
    @JsonKey(readValue: _readUserId) this.userId,
    @JsonKey(readValue: _readRole) this.role,
    @JsonKey(readValue: _readName) this.name = '',
    @JsonKey(readValue: _readPhone) this.phone = '',
    @JsonKey(readValue: _readEmail) this.email = '',
    @JsonKey(readValue: _readAddress) this.address = '',
    @JsonKey(readValue: _readGender) this.gender = '',
    @JsonKey(readValue: _readAvatarPath) this.avatarPath = '',
    @JsonKey(readValue: _readAvatarUrl) this.avatarUrl = '',
    @JsonKey(includeFromJson: false) this.avatar,
    @JsonKey(readValue: _readVehicleType) this.vehicleType = '',
    @JsonKey(readValue: _readPlateNumber) this.plateNumber = '',
    @JsonKey(readValue: _readRating) this.rating,
    @JsonKey(readValue: _readIsOnline) this.isOnline,
  });
  factory _Profile.fromJson(Map<String, dynamic> json) =>
      _$ProfileFromJson(json);

  @override
  @JsonKey(readValue: _readId)
  final String? id;
  @override
  @JsonKey(readValue: _readUserId)
  final String? userId;
  @override
  @JsonKey(readValue: _readRole)
  final String? role;
  @override
  @JsonKey(readValue: _readName)
  final String name;
  @override
  @JsonKey(readValue: _readPhone)
  final String phone;
  @override
  @JsonKey(readValue: _readEmail)
  final String email;
  @override
  @JsonKey(readValue: _readAddress)
  final String address;
  @override
  @JsonKey(readValue: _readGender)
  final String gender;
  @override
  @JsonKey(readValue: _readAvatarPath)
  final String avatarPath;
  @override
  @JsonKey(readValue: _readAvatarUrl)
  final String avatarUrl;
  @override
  @JsonKey(includeFromJson: false)
  final AvatarImage? avatar;
  @override
  @JsonKey(readValue: _readVehicleType)
  final String vehicleType;
  @override
  @JsonKey(readValue: _readPlateNumber)
  final String plateNumber;
  @override
  @JsonKey(readValue: _readRating)
  final double? rating;
  @override
  @JsonKey(readValue: _readIsOnline)
  final bool? isOnline;

  /// Create a copy of Profile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ProfileCopyWith<_Profile> get copyWith =>
      __$ProfileCopyWithImpl<_Profile>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Profile &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.role, role) || other.role == role) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.address, address) || other.address == address) &&
            (identical(other.gender, gender) || other.gender == gender) &&
            (identical(other.avatarPath, avatarPath) ||
                other.avatarPath == avatarPath) &&
            (identical(other.avatarUrl, avatarUrl) ||
                other.avatarUrl == avatarUrl) &&
            (identical(other.avatar, avatar) || other.avatar == avatar) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            (identical(other.plateNumber, plateNumber) ||
                other.plateNumber == plateNumber) &&
            (identical(other.rating, rating) || other.rating == rating) &&
            (identical(other.isOnline, isOnline) ||
                other.isOnline == isOnline));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      userId,
      role,
      name,
      phone,
      email,
      address,
      gender,
      avatarPath,
      avatarUrl,
      avatar,
      vehicleType,
      plateNumber,
      rating,
      isOnline,
    );
  }

  @override
  String toString() {
    return 'Profile(id: $id, userId: $userId, role: $role, name: $name, phone: $phone, email: $email, address: $address, gender: $gender, avatarPath: $avatarPath, avatarUrl: $avatarUrl, avatar: $avatar, vehicleType: $vehicleType, plateNumber: $plateNumber, rating: $rating, isOnline: $isOnline)';
  }
}

/// @nodoc
abstract mixin class _$ProfileCopyWith<$Res> implements $ProfileCopyWith<$Res> {
  factory _$ProfileCopyWith(_Profile value, $Res Function(_Profile) _then) =
      __$ProfileCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(readValue: _readId) String? id,
    @JsonKey(readValue: _readUserId) String? userId,
    @JsonKey(readValue: _readRole) String? role,
    @JsonKey(readValue: _readName) String name,
    @JsonKey(readValue: _readPhone) String phone,
    @JsonKey(readValue: _readEmail) String email,
    @JsonKey(readValue: _readAddress) String address,
    @JsonKey(readValue: _readGender) String gender,
    @JsonKey(readValue: _readAvatarPath) String avatarPath,
    @JsonKey(readValue: _readAvatarUrl) String avatarUrl,
    @JsonKey(includeFromJson: false) AvatarImage? avatar,
    @JsonKey(readValue: _readVehicleType) String vehicleType,
    @JsonKey(readValue: _readPlateNumber) String plateNumber,
    @JsonKey(readValue: _readRating) double? rating,
    @JsonKey(readValue: _readIsOnline) bool? isOnline,
  });

  @override
  $AvatarImageCopyWith<$Res>? get avatar;
}

/// @nodoc
class __$ProfileCopyWithImpl<$Res> implements _$ProfileCopyWith<$Res> {
  __$ProfileCopyWithImpl(this._self, this._then);

  final _Profile _self;
  final $Res Function(_Profile) _then;

  /// Create a copy of Profile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = freezed,
    Object? userId = freezed,
    Object? role = freezed,
    Object? name = null,
    Object? phone = null,
    Object? email = null,
    Object? address = null,
    Object? gender = null,
    Object? avatarPath = null,
    Object? avatarUrl = null,
    Object? avatar = freezed,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? rating = freezed,
    Object? isOnline = freezed,
  }) {
    return _then(
      _Profile(
        id: freezed == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String?,
        userId: freezed == userId
            ? _self.userId
            : userId // ignore: cast_nullable_to_non_nullable
                  as String?,
        role: freezed == role
            ? _self.role
            : role // ignore: cast_nullable_to_non_nullable
                  as String?,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: null == phone
            ? _self.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String,
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        address: null == address
            ? _self.address
            : address // ignore: cast_nullable_to_non_nullable
                  as String,
        gender: null == gender
            ? _self.gender
            : gender // ignore: cast_nullable_to_non_nullable
                  as String,
        avatarPath: null == avatarPath
            ? _self.avatarPath
            : avatarPath // ignore: cast_nullable_to_non_nullable
                  as String,
        avatarUrl: null == avatarUrl
            ? _self.avatarUrl
            : avatarUrl // ignore: cast_nullable_to_non_nullable
                  as String,
        avatar: freezed == avatar
            ? _self.avatar
            : avatar // ignore: cast_nullable_to_non_nullable
                  as AvatarImage?,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        plateNumber: null == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        rating: freezed == rating
            ? _self.rating
            : rating // ignore: cast_nullable_to_non_nullable
                  as double?,
        isOnline: freezed == isOnline
            ? _self.isOnline
            : isOnline // ignore: cast_nullable_to_non_nullable
                  as bool?,
      ),
    );
  }

  /// Create a copy of Profile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $AvatarImageCopyWith<$Res>? get avatar {
    if (_self.avatar == null) {
      return null;
    }

    return $AvatarImageCopyWith<$Res>(_self.avatar!, (value) {
      return _then(_self.copyWith(avatar: value));
    });
  }
}
