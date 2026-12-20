// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sign_in_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SignInState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SignInState);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc
class $SignInStateCopyWith<$Res> {
  $SignInStateCopyWith(SignInState _, $Res Function(SignInState) __);
}

/// @nodoc

class SignInInitial implements SignInState {
  const SignInInitial();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SignInInitial);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc

class SignInLoading implements SignInState {
  const SignInLoading({this.viaGoogle = false});

  @JsonKey()
  final bool viaGoogle;

  /// Create a copy of SignInState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignInLoadingCopyWith<SignInLoading> get copyWith =>
      _$SignInLoadingCopyWithImpl<SignInLoading>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignInLoading &&
            (identical(other.viaGoogle, viaGoogle) ||
                other.viaGoogle == viaGoogle));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, viaGoogle);
  }
}

/// @nodoc
abstract mixin class $SignInLoadingCopyWith<$Res>
    implements $SignInStateCopyWith<$Res> {
  factory $SignInLoadingCopyWith(
    SignInLoading value,
    $Res Function(SignInLoading) _then,
  ) = _$SignInLoadingCopyWithImpl;
  @useResult
  $Res call({bool viaGoogle});
}

/// @nodoc
class _$SignInLoadingCopyWithImpl<$Res>
    implements $SignInLoadingCopyWith<$Res> {
  _$SignInLoadingCopyWithImpl(this._self, this._then);

  final SignInLoading _self;
  final $Res Function(SignInLoading) _then;

  /// Create a copy of SignInState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? viaGoogle = null}) {
    return _then(
      SignInLoading(
        viaGoogle: null == viaGoogle
            ? _self.viaGoogle
            : viaGoogle // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class SignInGoogleProfileNeeded implements SignInState {
  const SignInGoogleProfileNeeded(this.draft);

  final GoogleSignUpDraft draft;

  /// Create a copy of SignInState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignInGoogleProfileNeededCopyWith<SignInGoogleProfileNeeded> get copyWith =>
      _$SignInGoogleProfileNeededCopyWithImpl<SignInGoogleProfileNeeded>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignInGoogleProfileNeeded &&
            (identical(other.draft, draft) || other.draft == draft));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, draft);
  }
}

/// @nodoc
abstract mixin class $SignInGoogleProfileNeededCopyWith<$Res>
    implements $SignInStateCopyWith<$Res> {
  factory $SignInGoogleProfileNeededCopyWith(
    SignInGoogleProfileNeeded value,
    $Res Function(SignInGoogleProfileNeeded) _then,
  ) = _$SignInGoogleProfileNeededCopyWithImpl;
  @useResult
  $Res call({GoogleSignUpDraft draft});

  $GoogleSignUpDraftCopyWith<$Res> get draft;
}

/// @nodoc
class _$SignInGoogleProfileNeededCopyWithImpl<$Res>
    implements $SignInGoogleProfileNeededCopyWith<$Res> {
  _$SignInGoogleProfileNeededCopyWithImpl(this._self, this._then);

  final SignInGoogleProfileNeeded _self;
  final $Res Function(SignInGoogleProfileNeeded) _then;

  /// Create a copy of SignInState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? draft = null}) {
    return _then(
      SignInGoogleProfileNeeded(
        null == draft
            ? _self.draft
            : draft // ignore: cast_nullable_to_non_nullable
                  as GoogleSignUpDraft,
      ),
    );
  }

  /// Create a copy of SignInState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $GoogleSignUpDraftCopyWith<$Res> get draft {
    return $GoogleSignUpDraftCopyWith<$Res>(_self.draft, (value) {
      return _then(_self.copyWith(draft: value));
    });
  }
}

/// @nodoc

class SignInSuccess implements SignInState {
  const SignInSuccess(this.credentials);

  final AuthCredentials credentials;

  /// Create a copy of SignInState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignInSuccessCopyWith<SignInSuccess> get copyWith =>
      _$SignInSuccessCopyWithImpl<SignInSuccess>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignInSuccess &&
            (identical(other.credentials, credentials) ||
                other.credentials == credentials));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, credentials);
  }
}

/// @nodoc
abstract mixin class $SignInSuccessCopyWith<$Res>
    implements $SignInStateCopyWith<$Res> {
  factory $SignInSuccessCopyWith(
    SignInSuccess value,
    $Res Function(SignInSuccess) _then,
  ) = _$SignInSuccessCopyWithImpl;
  @useResult
  $Res call({AuthCredentials credentials});

  $AuthCredentialsCopyWith<$Res> get credentials;
}

/// @nodoc
class _$SignInSuccessCopyWithImpl<$Res>
    implements $SignInSuccessCopyWith<$Res> {
  _$SignInSuccessCopyWithImpl(this._self, this._then);

  final SignInSuccess _self;
  final $Res Function(SignInSuccess) _then;

  /// Create a copy of SignInState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? credentials = null}) {
    return _then(
      SignInSuccess(
        null == credentials
            ? _self.credentials
            : credentials // ignore: cast_nullable_to_non_nullable
                  as AuthCredentials,
      ),
    );
  }

  /// Create a copy of SignInState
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

class SignInNeedsVerification implements SignInState {
  const SignInNeedsVerification(this.email);

  final String email;

  /// Create a copy of SignInState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignInNeedsVerificationCopyWith<SignInNeedsVerification> get copyWith =>
      _$SignInNeedsVerificationCopyWithImpl<SignInNeedsVerification>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignInNeedsVerification &&
            (identical(other.email, email) || other.email == email));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email);
  }
}

/// @nodoc
abstract mixin class $SignInNeedsVerificationCopyWith<$Res>
    implements $SignInStateCopyWith<$Res> {
  factory $SignInNeedsVerificationCopyWith(
    SignInNeedsVerification value,
    $Res Function(SignInNeedsVerification) _then,
  ) = _$SignInNeedsVerificationCopyWithImpl;
  @useResult
  $Res call({String email});
}

/// @nodoc
class _$SignInNeedsVerificationCopyWithImpl<$Res>
    implements $SignInNeedsVerificationCopyWith<$Res> {
  _$SignInNeedsVerificationCopyWithImpl(this._self, this._then);

  final SignInNeedsVerification _self;
  final $Res Function(SignInNeedsVerification) _then;

  /// Create a copy of SignInState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? email = null}) {
    return _then(
      SignInNeedsVerification(
        null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class SignInFailure implements SignInState {
  const SignInFailure(this.errorMessage);

  final String errorMessage;

  /// Create a copy of SignInState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignInFailureCopyWith<SignInFailure> get copyWith =>
      _$SignInFailureCopyWithImpl<SignInFailure>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignInFailure &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, errorMessage);
  }
}

/// @nodoc
abstract mixin class $SignInFailureCopyWith<$Res>
    implements $SignInStateCopyWith<$Res> {
  factory $SignInFailureCopyWith(
    SignInFailure value,
    $Res Function(SignInFailure) _then,
  ) = _$SignInFailureCopyWithImpl;
  @useResult
  $Res call({String errorMessage});
}

/// @nodoc
class _$SignInFailureCopyWithImpl<$Res>
    implements $SignInFailureCopyWith<$Res> {
  _$SignInFailureCopyWithImpl(this._self, this._then);

  final SignInFailure _self;
  final $Res Function(SignInFailure) _then;

  /// Create a copy of SignInState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? errorMessage = null}) {
    return _then(
      SignInFailure(
        null == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
