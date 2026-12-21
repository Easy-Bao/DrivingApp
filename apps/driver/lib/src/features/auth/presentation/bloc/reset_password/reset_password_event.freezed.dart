// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reset_password_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ResetPasswordEvent {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is ResetPasswordEvent);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc
class $ResetPasswordEventCopyWith<$Res> {
  $ResetPasswordEventCopyWith(
    ResetPasswordEvent _,
    $Res Function(ResetPasswordEvent) __,
  );
}

/// @nodoc

class ResetPasswordSubmitted implements ResetPasswordEvent {
  const ResetPasswordSubmitted({
    required this.email,
    required this.code,
    required this.newPassword,
  });

  final String email;
  final String code;
  final String newPassword;

  /// Create a copy of ResetPasswordEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ResetPasswordSubmittedCopyWith<ResetPasswordSubmitted> get copyWith =>
      _$ResetPasswordSubmittedCopyWithImpl<ResetPasswordSubmitted>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ResetPasswordSubmitted &&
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
abstract mixin class $ResetPasswordSubmittedCopyWith<$Res>
    implements $ResetPasswordEventCopyWith<$Res> {
  factory $ResetPasswordSubmittedCopyWith(
    ResetPasswordSubmitted value,
    $Res Function(ResetPasswordSubmitted) _then,
  ) = _$ResetPasswordSubmittedCopyWithImpl;
  @useResult
  $Res call({String email, String code, String newPassword});
}

/// @nodoc
class _$ResetPasswordSubmittedCopyWithImpl<$Res>
    implements $ResetPasswordSubmittedCopyWith<$Res> {
  _$ResetPasswordSubmittedCopyWithImpl(this._self, this._then);

  final ResetPasswordSubmitted _self;
  final $Res Function(ResetPasswordSubmitted) _then;

  /// Create a copy of ResetPasswordEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? email = null,
    Object? code = null,
    Object? newPassword = null,
  }) {
    return _then(
      ResetPasswordSubmitted(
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

class ResetPasswordCodeRequested implements ResetPasswordEvent {
  const ResetPasswordCodeRequested(this.email);

  final String email;

  /// Create a copy of ResetPasswordEvent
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
    implements $ResetPasswordEventCopyWith<$Res> {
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

  /// Create a copy of ResetPasswordEvent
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

class ResetPasswordCodeVerifyRequested implements ResetPasswordEvent {
  const ResetPasswordCodeVerifyRequested({
    required this.email,
    required this.code,
  });

  final String email;
  final String code;

  /// Create a copy of ResetPasswordEvent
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
    implements $ResetPasswordEventCopyWith<$Res> {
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

  /// Create a copy of ResetPasswordEvent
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

class ResetPasswordCodeVerificationReset implements ResetPasswordEvent {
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
