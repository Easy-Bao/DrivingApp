// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sign_up_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SignUpState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SignUpState);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc
class $SignUpStateCopyWith<$Res> {
  $SignUpStateCopyWith(SignUpState _, $Res Function(SignUpState) __);
}

/// @nodoc

class SignUpIdle implements SignUpState {
  const SignUpIdle();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SignUpIdle);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc

class SignUpLoading implements SignUpState {
  const SignUpLoading();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SignUpLoading);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc

class SignUpSuccess implements SignUpState {
  const SignUpSuccess(this.credentials);

  final AuthCredentials credentials;

  /// Create a copy of SignUpState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignUpSuccessCopyWith<SignUpSuccess> get copyWith =>
      _$SignUpSuccessCopyWithImpl<SignUpSuccess>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignUpSuccess &&
            (identical(other.credentials, credentials) ||
                other.credentials == credentials));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, credentials);
  }
}

/// @nodoc
abstract mixin class $SignUpSuccessCopyWith<$Res>
    implements $SignUpStateCopyWith<$Res> {
  factory $SignUpSuccessCopyWith(
    SignUpSuccess value,
    $Res Function(SignUpSuccess) _then,
  ) = _$SignUpSuccessCopyWithImpl;
  @useResult
  $Res call({AuthCredentials credentials});

  $AuthCredentialsCopyWith<$Res> get credentials;
}

/// @nodoc
class _$SignUpSuccessCopyWithImpl<$Res>
    implements $SignUpSuccessCopyWith<$Res> {
  _$SignUpSuccessCopyWithImpl(this._self, this._then);

  final SignUpSuccess _self;
  final $Res Function(SignUpSuccess) _then;

  /// Create a copy of SignUpState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? credentials = null}) {
    return _then(
      SignUpSuccess(
        null == credentials
            ? _self.credentials
            : credentials // ignore: cast_nullable_to_non_nullable
                  as AuthCredentials,
      ),
    );
  }

  /// Create a copy of SignUpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $AuthCredentialsCopyWith<$Res> get credentials {
    return $AuthCredentialsCopyWith<$Res>(_self.credentials, (value) {
      return _then(_self.copyWith(credentials: value));
    });
  }
}

/// @nodoc

class SignUpNeedsVerification implements SignUpState {
  const SignUpNeedsVerification(this.email);

  final String email;

  /// Create a copy of SignUpState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignUpNeedsVerificationCopyWith<SignUpNeedsVerification> get copyWith =>
      _$SignUpNeedsVerificationCopyWithImpl<SignUpNeedsVerification>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignUpNeedsVerification &&
            (identical(other.email, email) || other.email == email));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email);
  }
}

/// @nodoc
abstract mixin class $SignUpNeedsVerificationCopyWith<$Res>
    implements $SignUpStateCopyWith<$Res> {
  factory $SignUpNeedsVerificationCopyWith(
    SignUpNeedsVerification value,
    $Res Function(SignUpNeedsVerification) _then,
  ) = _$SignUpNeedsVerificationCopyWithImpl;
  @useResult
  $Res call({String email});
}

/// @nodoc
class _$SignUpNeedsVerificationCopyWithImpl<$Res>
    implements $SignUpNeedsVerificationCopyWith<$Res> {
  _$SignUpNeedsVerificationCopyWithImpl(this._self, this._then);

  final SignUpNeedsVerification _self;
  final $Res Function(SignUpNeedsVerification) _then;

  /// Create a copy of SignUpState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? email = null}) {
    return _then(
      SignUpNeedsVerification(
        null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class SignUpFailure implements SignUpState {
  const SignUpFailure(this.message);

  final String message;

  /// Create a copy of SignUpState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignUpFailureCopyWith<SignUpFailure> get copyWith =>
      _$SignUpFailureCopyWithImpl<SignUpFailure>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignUpFailure &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, message);
  }
}

/// @nodoc
abstract mixin class $SignUpFailureCopyWith<$Res>
    implements $SignUpStateCopyWith<$Res> {
  factory $SignUpFailureCopyWith(
    SignUpFailure value,
    $Res Function(SignUpFailure) _then,
  ) = _$SignUpFailureCopyWithImpl;
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$SignUpFailureCopyWithImpl<$Res>
    implements $SignUpFailureCopyWith<$Res> {
  _$SignUpFailureCopyWithImpl(this._self, this._then);

  final SignUpFailure _self;
  final $Res Function(SignUpFailure) _then;

  /// Create a copy of SignUpState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? message = null}) {
    return _then(
      SignUpFailure(
        null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
