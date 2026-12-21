// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sign_up_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SignUpEvent {
  String get name;
  String get phone;

  /// Create a copy of SignUpEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignUpEventCopyWith<SignUpEvent> get copyWith =>
      _$SignUpEventCopyWithImpl<SignUpEvent>(this as SignUpEvent, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as SignUpEvent;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignUpEvent &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.phone, _this.phone) ||
                other.phone == _this.phone));
  }

  @override
  int get hashCode {
    final _this = this as SignUpEvent;
    return Object.hash(runtimeType, _this.name, _this.phone);
  }
}

/// @nodoc
abstract mixin class $SignUpEventCopyWith<$Res> {
  factory $SignUpEventCopyWith(
    SignUpEvent value,
    $Res Function(SignUpEvent) _then,
  ) = _$SignUpEventCopyWithImpl;
  @useResult
  $Res call({String name, String phone});
}

/// @nodoc
class _$SignUpEventCopyWithImpl<$Res> implements $SignUpEventCopyWith<$Res> {
  _$SignUpEventCopyWithImpl(this._self, this._then);

  final SignUpEvent _self;
  final $Res Function(SignUpEvent) _then;

  /// Create a copy of SignUpEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? name = null, Object? phone = null}) {
    return _then(
      _self.copyWith(
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: null == phone
            ? _self.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class SignUpSubmitted implements SignUpEvent {
  const SignUpSubmitted({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
  });

  @override
  final String name;
  final String email;
  @override
  final String phone;
  final String password;

  /// Create a copy of SignUpEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignUpSubmittedCopyWith<SignUpSubmitted> get copyWith =>
      _$SignUpSubmittedCopyWithImpl<SignUpSubmitted>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignUpSubmitted &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.password, password) ||
                other.password == password));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, name, email, phone, password);
  }
}

/// @nodoc
abstract mixin class $SignUpSubmittedCopyWith<$Res>
    implements $SignUpEventCopyWith<$Res> {
  factory $SignUpSubmittedCopyWith(
    SignUpSubmitted value,
    $Res Function(SignUpSubmitted) _then,
  ) = _$SignUpSubmittedCopyWithImpl;
  @override
  @useResult
  $Res call({String name, String email, String phone, String password});
}

/// @nodoc
class _$SignUpSubmittedCopyWithImpl<$Res>
    implements $SignUpSubmittedCopyWith<$Res> {
  _$SignUpSubmittedCopyWithImpl(this._self, this._then);

  final SignUpSubmitted _self;
  final $Res Function(SignUpSubmitted) _then;

  /// Create a copy of SignUpEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? name = null,
    Object? email = null,
    Object? phone = null,
    Object? password = null,
  }) {
    return _then(
      SignUpSubmitted(
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: null == phone
            ? _self.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String,
        password: null == password
            ? _self.password
            : password // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class SignUpGoogleSubmitted implements SignUpEvent {
  const SignUpGoogleSubmitted({
    required this.draft,
    required this.name,
    required this.phone,
  });

  final GoogleSignUpDraft draft;
  @override
  final String name;
  @override
  final String phone;

  /// Create a copy of SignUpEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignUpGoogleSubmittedCopyWith<SignUpGoogleSubmitted> get copyWith =>
      _$SignUpGoogleSubmittedCopyWithImpl<SignUpGoogleSubmitted>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignUpGoogleSubmitted &&
            (identical(other.draft, draft) || other.draft == draft) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.phone, phone) || other.phone == phone));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, draft, name, phone);
  }
}

/// @nodoc
abstract mixin class $SignUpGoogleSubmittedCopyWith<$Res>
    implements $SignUpEventCopyWith<$Res> {
  factory $SignUpGoogleSubmittedCopyWith(
    SignUpGoogleSubmitted value,
    $Res Function(SignUpGoogleSubmitted) _then,
  ) = _$SignUpGoogleSubmittedCopyWithImpl;
  @override
  @useResult
  $Res call({GoogleSignUpDraft draft, String name, String phone});

  $GoogleSignUpDraftCopyWith<$Res> get draft;
}

/// @nodoc
class _$SignUpGoogleSubmittedCopyWithImpl<$Res>
    implements $SignUpGoogleSubmittedCopyWith<$Res> {
  _$SignUpGoogleSubmittedCopyWithImpl(this._self, this._then);

  final SignUpGoogleSubmitted _self;
  final $Res Function(SignUpGoogleSubmitted) _then;

  /// Create a copy of SignUpEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? draft = null, Object? name = null, Object? phone = null}) {
    return _then(
      SignUpGoogleSubmitted(
        draft: null == draft
            ? _self.draft
            : draft // ignore: cast_nullable_to_non_nullable
                  as GoogleSignUpDraft,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: null == phone
            ? _self.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }

  /// Create a copy of SignUpEvent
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

class SignUpInitial implements SignUpState {
  const SignUpInitial();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SignUpInitial);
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

class SignUpFailure implements SignUpState {
  const SignUpFailure(this.errorMessage);

  final String errorMessage;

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
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, errorMessage);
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
  $Res call({String errorMessage});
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
  $Res call({Object? errorMessage = null}) {
    return _then(
      SignUpFailure(
        null == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
