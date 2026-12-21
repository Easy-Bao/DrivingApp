// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reset_password_confirm_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ResetPasswordConfirmEvent {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordConfirmEvent);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc
class $ResetPasswordConfirmEventCopyWith<$Res> {
  $ResetPasswordConfirmEventCopyWith(
    ResetPasswordConfirmEvent _,
    $Res Function(ResetPasswordConfirmEvent) __,
  );
}

/// @nodoc

class ResetPasswordConfirmSubmitted implements ResetPasswordConfirmEvent {
  const ResetPasswordConfirmSubmitted({
    required this.email,
    required this.code,
    required this.newPassword,
  });

  final String email;
  final String code;
  final String newPassword;

  /// Create a copy of ResetPasswordConfirmEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ResetPasswordConfirmSubmittedCopyWith<ResetPasswordConfirmSubmitted>
  get copyWith =>
      _$ResetPasswordConfirmSubmittedCopyWithImpl<
        ResetPasswordConfirmSubmitted
      >(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordConfirmSubmitted &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.newPassword, newPassword) ||
                other.newPassword == newPassword));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email, code, newPassword);
  }
}

/// @nodoc
abstract mixin class $ResetPasswordConfirmSubmittedCopyWith<$Res>
    implements $ResetPasswordConfirmEventCopyWith<$Res> {
  factory $ResetPasswordConfirmSubmittedCopyWith(
    ResetPasswordConfirmSubmitted value,
    $Res Function(ResetPasswordConfirmSubmitted) _then,
  ) = _$ResetPasswordConfirmSubmittedCopyWithImpl;
  @useResult
  $Res call({String email, String code, String newPassword});
}

/// @nodoc
class _$ResetPasswordConfirmSubmittedCopyWithImpl<$Res>
    implements $ResetPasswordConfirmSubmittedCopyWith<$Res> {
  _$ResetPasswordConfirmSubmittedCopyWithImpl(this._self, this._then);

  final ResetPasswordConfirmSubmitted _self;
  final $Res Function(ResetPasswordConfirmSubmitted) _then;

  /// Create a copy of ResetPasswordConfirmEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? email = null,
    Object? code = null,
    Object? newPassword = null,
  }) {
    return _then(
      ResetPasswordConfirmSubmitted(
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        code: null == code
            ? _self.code
            : code // ignore: cast_nullable_to_non_nullable
                  as String,
        newPassword: null == newPassword
            ? _self.newPassword
            : newPassword // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class ResetPasswordCodeRequested implements ResetPasswordConfirmEvent {
  const ResetPasswordCodeRequested(this.email);

  final String email;

  /// Create a copy of ResetPasswordConfirmEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ResetPasswordCodeRequestedCopyWith<ResetPasswordCodeRequested>
  get copyWith =>
      _$ResetPasswordCodeRequestedCopyWithImpl<ResetPasswordCodeRequested>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordCodeRequested &&
            (identical(other.email, email) || other.email == email));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email);
  }
}

/// @nodoc
abstract mixin class $ResetPasswordCodeRequestedCopyWith<$Res>
    implements $ResetPasswordConfirmEventCopyWith<$Res> {
  factory $ResetPasswordCodeRequestedCopyWith(
    ResetPasswordCodeRequested value,
    $Res Function(ResetPasswordCodeRequested) _then,
  ) = _$ResetPasswordCodeRequestedCopyWithImpl;
  @useResult
  $Res call({String email});
}

/// @nodoc
class _$ResetPasswordCodeRequestedCopyWithImpl<$Res>
    implements $ResetPasswordCodeRequestedCopyWith<$Res> {
  _$ResetPasswordCodeRequestedCopyWithImpl(this._self, this._then);

  final ResetPasswordCodeRequested _self;
  final $Res Function(ResetPasswordCodeRequested) _then;

  /// Create a copy of ResetPasswordConfirmEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? email = null}) {
    return _then(
      ResetPasswordCodeRequested(
        null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class ResetPasswordCodeVerifyRequested implements ResetPasswordConfirmEvent {
  const ResetPasswordCodeVerifyRequested({
    required this.email,
    required this.code,
  });

  final String email;
  final String code;

  /// Create a copy of ResetPasswordConfirmEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ResetPasswordCodeVerifyRequestedCopyWith<ResetPasswordCodeVerifyRequested>
  get copyWith =>
      _$ResetPasswordCodeVerifyRequestedCopyWithImpl<
        ResetPasswordCodeVerifyRequested
      >(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordCodeVerifyRequested &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.code, code) || other.code == code));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email, code);
  }
}

/// @nodoc
abstract mixin class $ResetPasswordCodeVerifyRequestedCopyWith<$Res>
    implements $ResetPasswordConfirmEventCopyWith<$Res> {
  factory $ResetPasswordCodeVerifyRequestedCopyWith(
    ResetPasswordCodeVerifyRequested value,
    $Res Function(ResetPasswordCodeVerifyRequested) _then,
  ) = _$ResetPasswordCodeVerifyRequestedCopyWithImpl;
  @useResult
  $Res call({String email, String code});
}

/// @nodoc
class _$ResetPasswordCodeVerifyRequestedCopyWithImpl<$Res>
    implements $ResetPasswordCodeVerifyRequestedCopyWith<$Res> {
  _$ResetPasswordCodeVerifyRequestedCopyWithImpl(this._self, this._then);

  final ResetPasswordCodeVerifyRequested _self;
  final $Res Function(ResetPasswordCodeVerifyRequested) _then;

  /// Create a copy of ResetPasswordConfirmEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? email = null, Object? code = null}) {
    return _then(
      ResetPasswordCodeVerifyRequested(
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        code: null == code
            ? _self.code
            : code // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class ResetPasswordCodeVerificationReset implements ResetPasswordConfirmEvent {
  const ResetPasswordCodeVerificationReset();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordCodeVerificationReset);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc
mixin _$ResetPasswordConfirmState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordConfirmState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordConfirmState()';
  }
}

/// @nodoc
class $ResetPasswordConfirmStateCopyWith<$Res> {
  $ResetPasswordConfirmStateCopyWith(
    ResetPasswordConfirmState _,
    $Res Function(ResetPasswordConfirmState) __,
  );
}

/// @nodoc

class ResetPasswordConfirmInitial implements ResetPasswordConfirmState {
  const ResetPasswordConfirmInitial();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordConfirmInitial);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordConfirmState.initial()';
  }
}

/// @nodoc

class ResetPasswordConfirmLoading implements ResetPasswordConfirmState {
  const ResetPasswordConfirmLoading();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordConfirmLoading);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordConfirmState.loading()';
  }
}

/// @nodoc

class ResetPasswordConfirmSuccess implements ResetPasswordConfirmState {
  const ResetPasswordConfirmSuccess();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordConfirmSuccess);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordConfirmState.success()';
  }
}

/// @nodoc

class ResetPasswordConfirmFailure implements ResetPasswordConfirmState {
  const ResetPasswordConfirmFailure(this.errorMessage);

  final String errorMessage;

  /// Create a copy of ResetPasswordConfirmState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ResetPasswordConfirmFailureCopyWith<ResetPasswordConfirmFailure>
  get copyWith =>
      _$ResetPasswordConfirmFailureCopyWithImpl<ResetPasswordConfirmFailure>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordConfirmFailure &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, errorMessage);
  }

  @override
  String toString() {
    return 'ResetPasswordConfirmState.failure(errorMessage: $errorMessage)';
  }
}

/// @nodoc
abstract mixin class $ResetPasswordConfirmFailureCopyWith<$Res>
    implements $ResetPasswordConfirmStateCopyWith<$Res> {
  factory $ResetPasswordConfirmFailureCopyWith(
    ResetPasswordConfirmFailure value,
    $Res Function(ResetPasswordConfirmFailure) _then,
  ) = _$ResetPasswordConfirmFailureCopyWithImpl;
  @useResult
  $Res call({String errorMessage});
}

/// @nodoc
class _$ResetPasswordConfirmFailureCopyWithImpl<$Res>
    implements $ResetPasswordConfirmFailureCopyWith<$Res> {
  _$ResetPasswordConfirmFailureCopyWithImpl(this._self, this._then);

  final ResetPasswordConfirmFailure _self;
  final $Res Function(ResetPasswordConfirmFailure) _then;

  /// Create a copy of ResetPasswordConfirmState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? errorMessage = null}) {
    return _then(
      ResetPasswordConfirmFailure(
        null == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class ResetPasswordCodeResending implements ResetPasswordConfirmState {
  const ResetPasswordCodeResending();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordCodeResending);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordConfirmState.codeResending()';
  }
}

/// @nodoc

class ResetPasswordCodeSent implements ResetPasswordConfirmState {
  const ResetPasswordCodeSent();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is ResetPasswordCodeSent);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordConfirmState.codeSent()';
  }
}

/// @nodoc

class ResetPasswordCodeVerifying implements ResetPasswordConfirmState {
  const ResetPasswordCodeVerifying();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordCodeVerifying);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordConfirmState.codeVerifying()';
  }
}

/// @nodoc

class ResetPasswordCodeVerified implements ResetPasswordConfirmState {
  const ResetPasswordCodeVerified();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordCodeVerified);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordConfirmState.codeVerified()';
  }
}

/// @nodoc

class ResetPasswordCodeVerificationFailure
    implements ResetPasswordConfirmState {
  const ResetPasswordCodeVerificationFailure(this.errorMessage);

  final String errorMessage;

  /// Create a copy of ResetPasswordConfirmState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ResetPasswordCodeVerificationFailureCopyWith<
    ResetPasswordCodeVerificationFailure
  >
  get copyWith =>
      _$ResetPasswordCodeVerificationFailureCopyWithImpl<
        ResetPasswordCodeVerificationFailure
      >(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordCodeVerificationFailure &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, errorMessage);
  }

  @override
  String toString() {
    return 'ResetPasswordConfirmState.codeVerificationFailure(errorMessage: $errorMessage)';
  }
}

/// @nodoc
abstract mixin class $ResetPasswordCodeVerificationFailureCopyWith<$Res>
    implements $ResetPasswordConfirmStateCopyWith<$Res> {
  factory $ResetPasswordCodeVerificationFailureCopyWith(
    ResetPasswordCodeVerificationFailure value,
    $Res Function(ResetPasswordCodeVerificationFailure) _then,
  ) = _$ResetPasswordCodeVerificationFailureCopyWithImpl;
  @useResult
  $Res call({String errorMessage});
}

/// @nodoc
class _$ResetPasswordCodeVerificationFailureCopyWithImpl<$Res>
    implements $ResetPasswordCodeVerificationFailureCopyWith<$Res> {
  _$ResetPasswordCodeVerificationFailureCopyWithImpl(this._self, this._then);

  final ResetPasswordCodeVerificationFailure _self;
  final $Res Function(ResetPasswordCodeVerificationFailure) _then;

  /// Create a copy of ResetPasswordConfirmState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? errorMessage = null}) {
    return _then(
      ResetPasswordCodeVerificationFailure(
        null == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
