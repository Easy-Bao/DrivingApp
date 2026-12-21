// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'profile_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ProfileState {
  String get name;
  String get phone;
  String get email;
  String get address;
  String get gender;
  String get avatarPath;
  String get avatarUrl;
  AvatarImage? get avatar;
  bool get isLoading;
  bool get isSaving;
  String? get errorMessage;
  String? get saveErrorMessage;

  /// Create a copy of ProfileState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ProfileStateCopyWith<ProfileState> get copyWith =>
      _$ProfileStateCopyWithImpl<ProfileState>(
        this as ProfileState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as ProfileState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ProfileState &&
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
            (identical(other.isLoading, _this.isLoading) ||
                other.isLoading == _this.isLoading) &&
            (identical(other.isSaving, _this.isSaving) ||
                other.isSaving == _this.isSaving) &&
            (identical(other.errorMessage, _this.errorMessage) ||
                other.errorMessage == _this.errorMessage) &&
            (identical(other.saveErrorMessage, _this.saveErrorMessage) ||
                other.saveErrorMessage == _this.saveErrorMessage));
  }

  @override
  int get hashCode {
    final _this = this as ProfileState;
    return Object.hash(
      runtimeType,
      _this.name,
      _this.phone,
      _this.email,
      _this.address,
      _this.gender,
      _this.avatarPath,
      _this.avatarUrl,
      _this.avatar,
      _this.isLoading,
      _this.isSaving,
      _this.errorMessage,
      _this.saveErrorMessage,
    );
  }

  @override
  String toString() {
    final _this = this as ProfileState;
    return 'ProfileState(name: ${_this.name}, phone: ${_this.phone}, email: ${_this.email}, address: ${_this.address}, gender: ${_this.gender}, avatarPath: ${_this.avatarPath}, avatarUrl: ${_this.avatarUrl}, avatar: ${_this.avatar}, isLoading: ${_this.isLoading}, isSaving: ${_this.isSaving}, errorMessage: ${_this.errorMessage}, saveErrorMessage: ${_this.saveErrorMessage})';
  }
}

/// @nodoc
abstract mixin class $ProfileStateCopyWith<$Res> {
  factory $ProfileStateCopyWith(
    ProfileState value,
    $Res Function(ProfileState) _then,
  ) = _$ProfileStateCopyWithImpl;
  @useResult
  $Res call({
    String name,
    String phone,
    String email,
    String address,
    String gender,
    String avatarPath,
    String avatarUrl,
    AvatarImage? avatar,
    bool isLoading,
    bool isSaving,
    String? errorMessage,
    String? saveErrorMessage,
  });

  $AvatarImageCopyWith<$Res>? get avatar;
}

/// @nodoc
class _$ProfileStateCopyWithImpl<$Res> implements $ProfileStateCopyWith<$Res> {
  _$ProfileStateCopyWithImpl(this._self, this._then);

  final ProfileState _self;
  final $Res Function(ProfileState) _then;

  /// Create a copy of ProfileState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? name = null,
    Object? phone = null,
    Object? email = null,
    Object? address = null,
    Object? gender = null,
    Object? avatarPath = null,
    Object? avatarUrl = null,
    Object? avatar = freezed,
    Object? isLoading = null,
    Object? isSaving = null,
    Object? errorMessage = freezed,
    Object? saveErrorMessage = freezed,
  }) {
    return _then(
      ProfileState(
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
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        isSaving: null == isSaving
            ? _self.isSaving
            : isSaving // ignore: cast_nullable_to_non_nullable
                  as bool,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        saveErrorMessage: freezed == saveErrorMessage
            ? _self.saveErrorMessage
            : saveErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of ProfileState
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

class _ProfileState extends ProfileState {
  const _ProfileState({
    this.name = '',
    this.phone = '',
    this.email = '',
    this.address = '',
    this.gender = '',
    this.avatarPath = '',
    this.avatarUrl = '',
    this.avatar,
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.saveErrorMessage,
  }) : super._();

  @override
  @JsonKey()
  final String name;
  @override
  @JsonKey()
  final String phone;
  @override
  @JsonKey()
  final String email;
  @override
  @JsonKey()
  final String address;
  @override
  @JsonKey()
  final String gender;
  @override
  @JsonKey()
  final String avatarPath;
  @override
  @JsonKey()
  final String avatarUrl;
  @override
  final AvatarImage? avatar;
  @override
  @JsonKey()
  final bool isLoading;
  @override
  @JsonKey()
  final bool isSaving;
  @override
  final String? errorMessage;
  @override
  final String? saveErrorMessage;

  /// Create a copy of ProfileState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ProfileStateCopyWith<_ProfileState> get copyWith =>
      __$ProfileStateCopyWithImpl<_ProfileState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ProfileState &&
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
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.isSaving, isSaving) ||
                other.isSaving == isSaving) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage) &&
            (identical(other.saveErrorMessage, saveErrorMessage) ||
                other.saveErrorMessage == saveErrorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      name,
      phone,
      email,
      address,
      gender,
      avatarPath,
      avatarUrl,
      avatar,
      isLoading,
      isSaving,
      errorMessage,
      saveErrorMessage,
    );
  }

  @override
  String toString() {
    return 'ProfileState(name: $name, phone: $phone, email: $email, address: $address, gender: $gender, avatarPath: $avatarPath, avatarUrl: $avatarUrl, avatar: $avatar, isLoading: $isLoading, isSaving: $isSaving, errorMessage: $errorMessage, saveErrorMessage: $saveErrorMessage)';
  }
}

/// @nodoc
abstract mixin class _$ProfileStateCopyWith<$Res>
    implements $ProfileStateCopyWith<$Res> {
  factory _$ProfileStateCopyWith(
    _ProfileState value,
    $Res Function(_ProfileState) _then,
  ) = __$ProfileStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    String name,
    String phone,
    String email,
    String address,
    String gender,
    String avatarPath,
    String avatarUrl,
    AvatarImage? avatar,
    bool isLoading,
    bool isSaving,
    String? errorMessage,
    String? saveErrorMessage,
  });

  @override
  $AvatarImageCopyWith<$Res>? get avatar;
}

/// @nodoc
class __$ProfileStateCopyWithImpl<$Res>
    implements _$ProfileStateCopyWith<$Res> {
  __$ProfileStateCopyWithImpl(this._self, this._then);

  final _ProfileState _self;
  final $Res Function(_ProfileState) _then;

  /// Create a copy of ProfileState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? name = null,
    Object? phone = null,
    Object? email = null,
    Object? address = null,
    Object? gender = null,
    Object? avatarPath = null,
    Object? avatarUrl = null,
    Object? avatar = freezed,
    Object? isLoading = null,
    Object? isSaving = null,
    Object? errorMessage = freezed,
    Object? saveErrorMessage = freezed,
  }) {
    return _then(
      _ProfileState(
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
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        isSaving: null == isSaving
            ? _self.isSaving
            : isSaving // ignore: cast_nullable_to_non_nullable
                  as bool,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        saveErrorMessage: freezed == saveErrorMessage
            ? _self.saveErrorMessage
            : saveErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of ProfileState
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
