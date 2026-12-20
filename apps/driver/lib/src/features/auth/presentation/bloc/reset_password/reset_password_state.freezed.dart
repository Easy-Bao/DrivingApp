// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reset_password_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ResetPasswordState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is ResetPasswordState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordState()';
  }
}

/// @nodoc
class $ResetPasswordStateCopyWith<$Res> {
  $ResetPasswordStateCopyWith(
    ResetPasswordState _,
    $Res Function(ResetPasswordState) __,
  );
}

/// @nodoc

class ResetPasswordInitial implements ResetPasswordState {
  const ResetPasswordInitial();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is ResetPasswordInitial);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordState.initial()';
  }
}

/// @nodoc

class ResetPasswordLoading implements ResetPasswordState {
  const ResetPasswordLoading();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is ResetPasswordLoading);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordState.loading()';
  }
}

/// @nodoc

class ResetPasswordSuccess implements ResetPasswordState {
  const ResetPasswordSuccess();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is ResetPasswordSuccess);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordState.success()';
  }
}

/// @nodoc

class ResetPasswordFailure implements ResetPasswordState {
  const ResetPasswordFailure(this.errorMessage);

  final String errorMessage;

  /// Create a copy of ResetPasswordState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ResetPasswordFailureCopyWith<ResetPasswordFailure> get copyWith =>
      _$ResetPasswordFailureCopyWithImpl<ResetPasswordFailure>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordFailure &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, errorMessage);
  }

  @override
  String toString() {
    return 'ResetPasswordState.failure(errorMessage: $errorMessage)';
  }
}

/// @nodoc
abstract mixin class $ResetPasswordFailureCopyWith<$Res>
    implements $ResetPasswordStateCopyWith<$Res> {
  factory $ResetPasswordFailureCopyWith(
    ResetPasswordFailure value,
    $Res Function(ResetPasswordFailure) _then,
  ) = _$ResetPasswordFailureCopyWithImpl;
  @useResult
  $Res call({String errorMessage});
}

/// @nodoc
class _$ResetPasswordFailureCopyWithImpl<$Res>
    implements $ResetPasswordFailureCopyWith<$Res> {
  _$ResetPasswordFailureCopyWithImpl(this._self, this._then);

  final ResetPasswordFailure _self;
  final $Res Function(ResetPasswordFailure) _then;

  /// Create a copy of ResetPasswordState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? errorMessage = null}) {
    return _then(
      ResetPasswordFailure(
        null == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class ResetPasswordResending implements ResetPasswordState {
  const ResetPasswordResending();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is ResetPasswordResending);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'ResetPasswordState.resending()';
  }
}

/// @nodoc

class ResetPasswordCodeSent implements ResetPasswordState {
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
    return 'ResetPasswordState.codeSent()';
  }
}

/// @nodoc

class ResetPasswordResendFailure implements ResetPasswordState {
  const ResetPasswordResendFailure(this.errorMessage);

  final String errorMessage;

  /// Create a copy of ResetPasswordState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ResetPasswordResendFailureCopyWith<ResetPasswordResendFailure>
  get copyWith =>
      _$ResetPasswordResendFailureCopyWithImpl<ResetPasswordResendFailure>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordResendFailure &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, errorMessage);
  }

  @override
  String toString() {
    return 'ResetPasswordState.resendFailure(errorMessage: $errorMessage)';
  }
}

/// @nodoc
abstract mixin class $ResetPasswordResendFailureCopyWith<$Res>
    implements $ResetPasswordStateCopyWith<$Res> {
  factory $ResetPasswordResendFailureCopyWith(
    ResetPasswordResendFailure value,
    $Res Function(ResetPasswordResendFailure) _then,
  ) = _$ResetPasswordResendFailureCopyWithImpl;
  @useResult
  $Res call({String errorMessage});
}

/// @nodoc
class _$ResetPasswordResendFailureCopyWithImpl<$Res>
    implements $ResetPasswordResendFailureCopyWith<$Res> {
  _$ResetPasswordResendFailureCopyWithImpl(this._self, this._then);

  final ResetPasswordResendFailure _self;
  final $Res Function(ResetPasswordResendFailure) _then;

  /// Create a copy of ResetPasswordState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? errorMessage = null}) {
    return _then(
      ResetPasswordResendFailure(
        null == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class ResetPasswordCodeVerifying implements ResetPasswordState {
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
    return 'ResetPasswordState.codeVerifying()';
  }
}

/// @nodoc

class ResetPasswordCodeVerified implements ResetPasswordState {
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
    return 'ResetPasswordState.codeVerified()';
  }
}

/// @nodoc

class ResetPasswordCodeVerificationFailure implements ResetPasswordState {
  const ResetPasswordCodeVerificationFailure(this.errorMessage);

  final String errorMessage;

  /// Create a copy of ResetPasswordState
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
    return 'ResetPasswordState.codeVerificationFailure(errorMessage: $errorMessage)';
  }
}

/// @nodoc
abstract mixin class $ResetPasswordCodeVerificationFailureCopyWith<$Res>
    implements $ResetPasswordStateCopyWith<$Res> {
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

  /// Create a copy of ResetPasswordState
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
