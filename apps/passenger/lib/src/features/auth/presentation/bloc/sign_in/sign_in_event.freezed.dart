// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sign_in_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SignInEvent {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SignInEvent);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc
class $SignInEventCopyWith<$Res> {
  $SignInEventCopyWith(SignInEvent _, $Res Function(SignInEvent) __);
}

/// @nodoc

class SignInSubmitted implements SignInEvent {
  const SignInSubmitted({
    required this.email,
    required this.password,
    this.rememberMe = false,
  });

  final String email;
  final String password;
  @JsonKey()
  final bool rememberMe;

  /// Create a copy of SignInEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SignInSubmittedCopyWith<SignInSubmitted> get copyWith =>
      _$SignInSubmittedCopyWithImpl<SignInSubmitted>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignInSubmitted &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.password, password) ||
                other.password == password) &&
            (identical(other.rememberMe, rememberMe) ||
                other.rememberMe == rememberMe));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email, password, rememberMe);
  }
}

/// @nodoc
abstract mixin class $SignInSubmittedCopyWith<$Res>
    implements $SignInEventCopyWith<$Res> {
  factory $SignInSubmittedCopyWith(
    SignInSubmitted value,
    $Res Function(SignInSubmitted) _then,
  ) = _$SignInSubmittedCopyWithImpl;
  @useResult
  $Res call({String email, String password, bool rememberMe});
}

/// @nodoc
class _$SignInSubmittedCopyWithImpl<$Res>
    implements $SignInSubmittedCopyWith<$Res> {
  _$SignInSubmittedCopyWithImpl(this._self, this._then);

  final SignInSubmitted _self;
  final $Res Function(SignInSubmitted) _then;

  /// Create a copy of SignInEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? email = null,
    Object? password = null,
    Object? rememberMe = null,
  }) {
    return _then(
      SignInSubmitted(
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        password: null == password
            ? _self.password
            : password // ignore: cast_nullable_to_non_nullable
                  as String,
        rememberMe: null == rememberMe
            ? _self.rememberMe
            : rememberMe // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class SignInWithGoogleRequested implements SignInEvent {
  const SignInWithGoogleRequested();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SignInWithGoogleRequested);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}
