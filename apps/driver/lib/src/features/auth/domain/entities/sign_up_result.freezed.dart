// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sign_up_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SignUpResult {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SignUpResult);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc
class $SignUpResultCopyWith<$Res> {
  $SignUpResultCopyWith(SignUpResult _, $Res Function(SignUpResult) __);
}

/// @nodoc

class SignUpVerificationRequired implements SignUpResult {
  const SignUpVerificationRequired({required this.email});

  final String email;

  /// Create a copy of SignUpResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignUpVerificationRequiredCopyWith<SignUpVerificationRequired>
  get copyWith =>
      _$SignUpVerificationRequiredCopyWithImpl<SignUpVerificationRequired>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignUpVerificationRequired &&
            (identical(other.email, email) || other.email == email));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email);
  }
}

/// @nodoc
abstract mixin class $SignUpVerificationRequiredCopyWith<$Res>
    implements $SignUpResultCopyWith<$Res> {
  factory $SignUpVerificationRequiredCopyWith(
    SignUpVerificationRequired value,
    $Res Function(SignUpVerificationRequired) _then,
  ) = _$SignUpVerificationRequiredCopyWithImpl;
  @useResult
  $Res call({String email});
}

/// @nodoc
class _$SignUpVerificationRequiredCopyWithImpl<$Res>
    implements $SignUpVerificationRequiredCopyWith<$Res> {
  _$SignUpVerificationRequiredCopyWithImpl(this._self, this._then);

  final SignUpVerificationRequired _self;
  final $Res Function(SignUpVerificationRequired) _then;

  /// Create a copy of SignUpResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? email = null}) {
    return _then(
      SignUpVerificationRequired(
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class SignUpAuthenticated implements SignUpResult {
  const SignUpAuthenticated(this.credentials);

  final AuthCredentials credentials;

  /// Create a copy of SignUpResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignUpAuthenticatedCopyWith<SignUpAuthenticated> get copyWith =>
      _$SignUpAuthenticatedCopyWithImpl<SignUpAuthenticated>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignUpAuthenticated &&
            (identical(other.credentials, credentials) ||
                other.credentials == credentials));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, credentials);
  }
}

/// @nodoc
abstract mixin class $SignUpAuthenticatedCopyWith<$Res>
    implements $SignUpResultCopyWith<$Res> {
  factory $SignUpAuthenticatedCopyWith(
    SignUpAuthenticated value,
    $Res Function(SignUpAuthenticated) _then,
  ) = _$SignUpAuthenticatedCopyWithImpl;
  @useResult
  $Res call({AuthCredentials credentials});

  $AuthCredentialsCopyWith<$Res> get credentials;
}

/// @nodoc
class _$SignUpAuthenticatedCopyWithImpl<$Res>
    implements $SignUpAuthenticatedCopyWith<$Res> {
  _$SignUpAuthenticatedCopyWithImpl(this._self, this._then);

  final SignUpAuthenticated _self;
  final $Res Function(SignUpAuthenticated) _then;

  /// Create a copy of SignUpResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? credentials = null}) {
    return _then(
      SignUpAuthenticated(
        null == credentials
            ? _self.credentials
            : credentials // ignore: cast_nullable_to_non_nullable
                  as AuthCredentials,
      ),
    );
  }

  /// Create a copy of SignUpResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $AuthCredentialsCopyWith<$Res> get credentials {
    return $AuthCredentialsCopyWith<$Res>(_self.credentials, (value) {
      return _then(_self.copyWith(credentials: value));
    });
  }
}
