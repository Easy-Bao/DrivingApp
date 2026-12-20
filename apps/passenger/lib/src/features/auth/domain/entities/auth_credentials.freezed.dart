// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'auth_credentials.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AuthCredentials {
  @JsonKey(readValue: _readPassengerId, fromJson: _identifier)
  String get passengerId;
  @JsonKey(readValue: _readPassengerName, fromJson: _text)
  String get passengerName;
  @JsonKey(readValue: _readPassengerEmail, fromJson: _text)
  String get passengerEmail;
  @JsonKey(readValue: _readPassengerPhone, fromJson: _text)
  String get passengerPhone;
  @JsonKey(fromJson: _text)
  String get token;
  String get refreshToken;
  bool get needsVerification;

  /// Create a copy of AuthCredentials
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AuthCredentialsCopyWith<AuthCredentials> get copyWith =>
      _$AuthCredentialsCopyWithImpl<AuthCredentials>(
        this as AuthCredentials,
        _$identity,
      );

  /// Serializes this AuthCredentials to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as AuthCredentials;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AuthCredentials &&
            (identical(other.passengerId, _this.passengerId) ||
                other.passengerId == _this.passengerId) &&
            (identical(other.passengerName, _this.passengerName) ||
                other.passengerName == _this.passengerName) &&
            (identical(other.passengerEmail, _this.passengerEmail) ||
                other.passengerEmail == _this.passengerEmail) &&
            (identical(other.passengerPhone, _this.passengerPhone) ||
                other.passengerPhone == _this.passengerPhone) &&
            (identical(other.token, _this.token) ||
                other.token == _this.token) &&
            (identical(other.refreshToken, _this.refreshToken) ||
                other.refreshToken == _this.refreshToken) &&
            (identical(other.needsVerification, _this.needsVerification) ||
                other.needsVerification == _this.needsVerification));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as AuthCredentials;
    return Object.hash(
      runtimeType,
      _this.passengerId,
      _this.passengerName,
      _this.passengerEmail,
      _this.passengerPhone,
      _this.token,
      _this.refreshToken,
      _this.needsVerification,
    );
  }
}

/// @nodoc
abstract mixin class $AuthCredentialsCopyWith<$Res> {
  factory $AuthCredentialsCopyWith(
    AuthCredentials value,
    $Res Function(AuthCredentials) _then,
  ) = _$AuthCredentialsCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(readValue: _readPassengerId, fromJson: _identifier)
    String passengerId,
    @JsonKey(readValue: _readPassengerName, fromJson: _text)
    String passengerName,
    @JsonKey(readValue: _readPassengerEmail, fromJson: _text)
    String passengerEmail,
    @JsonKey(readValue: _readPassengerPhone, fromJson: _text)
    String passengerPhone,
    @JsonKey(fromJson: _text) String token,
    String refreshToken,
    bool needsVerification,
  });
}

/// @nodoc
class _$AuthCredentialsCopyWithImpl<$Res>
    implements $AuthCredentialsCopyWith<$Res> {
  _$AuthCredentialsCopyWithImpl(this._self, this._then);

  final AuthCredentials _self;
  final $Res Function(AuthCredentials) _then;

  /// Create a copy of AuthCredentials
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? passengerId = null,
    Object? passengerName = null,
    Object? passengerEmail = null,
    Object? passengerPhone = null,
    Object? token = null,
    Object? refreshToken = null,
    Object? needsVerification = null,
  }) {
    return _then(
      AuthCredentials(
        passengerId: null == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerName: null == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerEmail: null == passengerEmail
            ? _self.passengerEmail
            : passengerEmail // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerPhone: null == passengerPhone
            ? _self.passengerPhone
            : passengerPhone // ignore: cast_nullable_to_non_nullable
                  as String,
        token: null == token
            ? _self.token
            : token // ignore: cast_nullable_to_non_nullable
                  as String,
        refreshToken: null == refreshToken
            ? _self.refreshToken
            : refreshToken // ignore: cast_nullable_to_non_nullable
                  as String,
        needsVerification: null == needsVerification
            ? _self.needsVerification
            : needsVerification // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(createToJson: true)
class _AuthCredentials extends AuthCredentials {
  const _AuthCredentials({
    @JsonKey(readValue: _readPassengerId, fromJson: _identifier)
    required this.passengerId,
    @JsonKey(readValue: _readPassengerName, fromJson: _text)
    required this.passengerName,
    @JsonKey(readValue: _readPassengerEmail, fromJson: _text)
    required this.passengerEmail,
    @JsonKey(readValue: _readPassengerPhone, fromJson: _text)
    required this.passengerPhone,
    @JsonKey(fromJson: _text) required this.token,
    this.refreshToken = '',
    this.needsVerification = false,
  }) : super._();
  factory _AuthCredentials.fromJson(Map<String, dynamic> json) =>
      _$AuthCredentialsFromJson(json);

  @override
  @JsonKey(readValue: _readPassengerId, fromJson: _identifier)
  final String passengerId;
  @override
  @JsonKey(readValue: _readPassengerName, fromJson: _text)
  final String passengerName;
  @override
  @JsonKey(readValue: _readPassengerEmail, fromJson: _text)
  final String passengerEmail;
  @override
  @JsonKey(readValue: _readPassengerPhone, fromJson: _text)
  final String passengerPhone;
  @override
  @JsonKey(fromJson: _text)
  final String token;
  @override
  @JsonKey()
  final String refreshToken;
  @override
  @JsonKey()
  final bool needsVerification;

  /// Create a copy of AuthCredentials
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$AuthCredentialsCopyWith<_AuthCredentials> get copyWith =>
      __$AuthCredentialsCopyWithImpl<_AuthCredentials>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$AuthCredentialsToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _AuthCredentials &&
            (identical(other.passengerId, passengerId) ||
                other.passengerId == passengerId) &&
            (identical(other.passengerName, passengerName) ||
                other.passengerName == passengerName) &&
            (identical(other.passengerEmail, passengerEmail) ||
                other.passengerEmail == passengerEmail) &&
            (identical(other.passengerPhone, passengerPhone) ||
                other.passengerPhone == passengerPhone) &&
            (identical(other.token, token) || other.token == token) &&
            (identical(other.refreshToken, refreshToken) ||
                other.refreshToken == refreshToken) &&
            (identical(other.needsVerification, needsVerification) ||
                other.needsVerification == needsVerification));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      passengerId,
      passengerName,
      passengerEmail,
      passengerPhone,
      token,
      refreshToken,
      needsVerification,
    );
  }
}

/// @nodoc
abstract mixin class _$AuthCredentialsCopyWith<$Res>
    implements $AuthCredentialsCopyWith<$Res> {
  factory _$AuthCredentialsCopyWith(
    _AuthCredentials value,
    $Res Function(_AuthCredentials) _then,
  ) = __$AuthCredentialsCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(readValue: _readPassengerId, fromJson: _identifier)
    String passengerId,
    @JsonKey(readValue: _readPassengerName, fromJson: _text)
    String passengerName,
    @JsonKey(readValue: _readPassengerEmail, fromJson: _text)
    String passengerEmail,
    @JsonKey(readValue: _readPassengerPhone, fromJson: _text)
    String passengerPhone,
    @JsonKey(fromJson: _text) String token,
    String refreshToken,
    bool needsVerification,
  });
}

/// @nodoc
class __$AuthCredentialsCopyWithImpl<$Res>
    implements _$AuthCredentialsCopyWith<$Res> {
  __$AuthCredentialsCopyWithImpl(this._self, this._then);

  final _AuthCredentials _self;
  final $Res Function(_AuthCredentials) _then;

  /// Create a copy of AuthCredentials
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? passengerId = null,
    Object? passengerName = null,
    Object? passengerEmail = null,
    Object? passengerPhone = null,
    Object? token = null,
    Object? refreshToken = null,
    Object? needsVerification = null,
  }) {
    return _then(
      _AuthCredentials(
        passengerId: null == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerName: null == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerEmail: null == passengerEmail
            ? _self.passengerEmail
            : passengerEmail // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerPhone: null == passengerPhone
            ? _self.passengerPhone
            : passengerPhone // ignore: cast_nullable_to_non_nullable
                  as String,
        token: null == token
            ? _self.token
            : token // ignore: cast_nullable_to_non_nullable
                  as String,
        refreshToken: null == refreshToken
            ? _self.refreshToken
            : refreshToken // ignore: cast_nullable_to_non_nullable
                  as String,
        needsVerification: null == needsVerification
            ? _self.needsVerification
            : needsVerification // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
