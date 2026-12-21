// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'forgot_password_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ForgotPasswordEvent {
  String get email;

  /// Create a copy of ForgotPasswordEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ForgotPasswordEventCopyWith<ForgotPasswordEvent> get copyWith =>
      _$ForgotPasswordEventCopyWithImpl<ForgotPasswordEvent>(
        this as ForgotPasswordEvent,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as ForgotPasswordEvent;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ForgotPasswordEvent &&
            (identical(other.email, _this.email) ||
                other.email == _this.email));
  }

  @override
  int get hashCode {
    final _this = this as ForgotPasswordEvent;
    return Object.hash(runtimeType, _this.email);
  }

  @override
  String toString() {
    final _this = this as ForgotPasswordEvent;
    return 'ForgotPasswordEvent(email: ${_this.email})';
  }
}

/// @nodoc
abstract mixin class $ForgotPasswordEventCopyWith<$Res> {
  factory $ForgotPasswordEventCopyWith(
    ForgotPasswordEvent value,
    $Res Function(ForgotPasswordEvent) _then,
  ) = _$ForgotPasswordEventCopyWithImpl;
  @useResult
  $Res call({String email});
}

/// @nodoc
class _$ForgotPasswordEventCopyWithImpl<$Res>
    implements $ForgotPasswordEventCopyWith<$Res> {
  _$ForgotPasswordEventCopyWithImpl(this._self, this._then);

  final ForgotPasswordEvent _self;
  final $Res Function(ForgotPasswordEvent) _then;

  /// Create a copy of ForgotPasswordEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? email = null}) {
    return _then(
      ForgotPasswordEvent.submitted(
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class ForgotPasswordSubmitted implements ForgotPasswordEvent {
  const ForgotPasswordSubmitted({required this.email});

  @override
  final String email;

  /// Create a copy of ForgotPasswordEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ForgotPasswordSubmittedCopyWith<ForgotPasswordSubmitted> get copyWith =>
      _$ForgotPasswordSubmittedCopyWithImpl<ForgotPasswordSubmitted>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ForgotPasswordSubmitted &&
            (identical(other.email, email) || other.email == email));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email);
  }

  @override
  String toString() {
    return 'ForgotPasswordEvent.submitted(email: $email)';
  }
}

/// @nodoc
abstract mixin class $ForgotPasswordSubmittedCopyWith<$Res>
    implements $ForgotPasswordEventCopyWith<$Res> {
  factory $ForgotPasswordSubmittedCopyWith(
    ForgotPasswordSubmitted value,
    $Res Function(ForgotPasswordSubmitted) _then,
  ) = _$ForgotPasswordSubmittedCopyWithImpl;
  @override
  @useResult
  $Res call({String email});
}

/// @nodoc
class _$ForgotPasswordSubmittedCopyWithImpl<$Res>
    implements $ForgotPasswordSubmittedCopyWith<$Res> {
  _$ForgotPasswordSubmittedCopyWithImpl(this._self, this._then);

  final ForgotPasswordSubmitted _self;
  final $Res Function(ForgotPasswordSubmitted) _then;

  /// Create a copy of ForgotPasswordEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? email = null}) {
    return _then(
      ForgotPasswordSubmitted(
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
