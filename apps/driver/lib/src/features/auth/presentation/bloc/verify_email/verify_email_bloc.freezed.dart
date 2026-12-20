// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'verify_email_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$VerifyEmailEvent {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is VerifyEmailEvent);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc
class $VerifyEmailEventCopyWith<$Res> {
  $VerifyEmailEventCopyWith(
    VerifyEmailEvent _,
    $Res Function(VerifyEmailEvent) __,
  );
}

/// @nodoc

class VerifyEmailTimerStarted implements VerifyEmailEvent {
  const VerifyEmailTimerStarted();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is VerifyEmailTimerStarted);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc

class VerifyEmailTimerTicked implements VerifyEmailEvent {
  const VerifyEmailTimerTicked(this.secondsRemaining);

  final int secondsRemaining;

  /// Create a copy of VerifyEmailEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailTimerTickedCopyWith<VerifyEmailTimerTicked> get copyWith =>
      _$VerifyEmailTimerTickedCopyWithImpl<VerifyEmailTimerTicked>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailTimerTicked &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }
}

/// @nodoc
abstract mixin class $VerifyEmailTimerTickedCopyWith<$Res>
    implements $VerifyEmailEventCopyWith<$Res> {
  factory $VerifyEmailTimerTickedCopyWith(
    VerifyEmailTimerTicked value,
    $Res Function(VerifyEmailTimerTicked) _then,
  ) = _$VerifyEmailTimerTickedCopyWithImpl;
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyEmailTimerTickedCopyWithImpl<$Res>
    implements $VerifyEmailTimerTickedCopyWith<$Res> {
  _$VerifyEmailTimerTickedCopyWithImpl(this._self, this._then);

  final VerifyEmailTimerTicked _self;
  final $Res Function(VerifyEmailTimerTicked) _then;

  /// Create a copy of VerifyEmailEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyEmailTimerTicked(
        null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyEmailSubmitted implements VerifyEmailEvent {
  const VerifyEmailSubmitted({required this.email, required this.code});

  final String email;
  final String code;

  /// Create a copy of VerifyEmailEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailSubmittedCopyWith<VerifyEmailSubmitted> get copyWith =>
      _$VerifyEmailSubmittedCopyWithImpl<VerifyEmailSubmitted>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailSubmitted &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.code, code) || other.code == code));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email, code);
  }
}

/// @nodoc
abstract mixin class $VerifyEmailSubmittedCopyWith<$Res>
    implements $VerifyEmailEventCopyWith<$Res> {
  factory $VerifyEmailSubmittedCopyWith(
    VerifyEmailSubmitted value,
    $Res Function(VerifyEmailSubmitted) _then,
  ) = _$VerifyEmailSubmittedCopyWithImpl;
  @useResult
  $Res call({String email, String code});
}

/// @nodoc
class _$VerifyEmailSubmittedCopyWithImpl<$Res>
    implements $VerifyEmailSubmittedCopyWith<$Res> {
  _$VerifyEmailSubmittedCopyWithImpl(this._self, this._then);

  final VerifyEmailSubmitted _self;
  final $Res Function(VerifyEmailSubmitted) _then;

  /// Create a copy of VerifyEmailEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? email = null, Object? code = null}) {
    return _then(
      VerifyEmailSubmitted(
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

class VerifyEmailResendRequested implements VerifyEmailEvent {
  const VerifyEmailResendRequested(this.email);

  final String email;

  /// Create a copy of VerifyEmailEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailResendRequestedCopyWith<VerifyEmailResendRequested>
  get copyWith =>
      _$VerifyEmailResendRequestedCopyWithImpl<VerifyEmailResendRequested>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailResendRequested &&
            (identical(other.email, email) || other.email == email));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email);
  }
}

/// @nodoc
abstract mixin class $VerifyEmailResendRequestedCopyWith<$Res>
    implements $VerifyEmailEventCopyWith<$Res> {
  factory $VerifyEmailResendRequestedCopyWith(
    VerifyEmailResendRequested value,
    $Res Function(VerifyEmailResendRequested) _then,
  ) = _$VerifyEmailResendRequestedCopyWithImpl;
  @useResult
  $Res call({String email});
}

/// @nodoc
class _$VerifyEmailResendRequestedCopyWithImpl<$Res>
    implements $VerifyEmailResendRequestedCopyWith<$Res> {
  _$VerifyEmailResendRequestedCopyWithImpl(this._self, this._then);

  final VerifyEmailResendRequested _self;
  final $Res Function(VerifyEmailResendRequested) _then;

  /// Create a copy of VerifyEmailEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? email = null}) {
    return _then(
      VerifyEmailResendRequested(
        null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$VerifyEmailState {
  int get secondsRemaining;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailStateCopyWith<VerifyEmailState> get copyWith =>
      _$VerifyEmailStateCopyWithImpl<VerifyEmailState>(
        this as VerifyEmailState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as VerifyEmailState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailState &&
            (identical(other.secondsRemaining, _this.secondsRemaining) ||
                other.secondsRemaining == _this.secondsRemaining));
  }

  @override
  int get hashCode {
    final _this = this as VerifyEmailState;
    return Object.hash(runtimeType, _this.secondsRemaining);
  }

  @override
  String toString() {
    final _this = this as VerifyEmailState;
    return 'VerifyEmailState(secondsRemaining: ${_this.secondsRemaining})';
  }
}

/// @nodoc
abstract mixin class $VerifyEmailStateCopyWith<$Res> {
  factory $VerifyEmailStateCopyWith(
    VerifyEmailState value,
    $Res Function(VerifyEmailState) _then,
  ) = _$VerifyEmailStateCopyWithImpl;
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyEmailStateCopyWithImpl<$Res>
    implements $VerifyEmailStateCopyWith<$Res> {
  _$VerifyEmailStateCopyWithImpl(this._self, this._then);

  final VerifyEmailState _self;
  final $Res Function(VerifyEmailState) _then;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      _self.copyWith(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyEmailInitial extends VerifyEmailState {
  const VerifyEmailInitial({
    this.secondsRemaining = VerifyEmailBloc.resendCooldownSeconds,
  }) : super._();

  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailInitialCopyWith<VerifyEmailInitial> get copyWith =>
      _$VerifyEmailInitialCopyWithImpl<VerifyEmailInitial>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailInitial &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyEmailState.initial(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyEmailInitialCopyWith<$Res>
    implements $VerifyEmailStateCopyWith<$Res> {
  factory $VerifyEmailInitialCopyWith(
    VerifyEmailInitial value,
    $Res Function(VerifyEmailInitial) _then,
  ) = _$VerifyEmailInitialCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyEmailInitialCopyWithImpl<$Res>
    implements $VerifyEmailInitialCopyWith<$Res> {
  _$VerifyEmailInitialCopyWithImpl(this._self, this._then);

  final VerifyEmailInitial _self;
  final $Res Function(VerifyEmailInitial) _then;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyEmailInitial(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyEmailWaiting extends VerifyEmailState {
  const VerifyEmailWaiting(this.secondsRemaining) : super._();

  @override
  final int secondsRemaining;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailWaitingCopyWith<VerifyEmailWaiting> get copyWith =>
      _$VerifyEmailWaitingCopyWithImpl<VerifyEmailWaiting>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailWaiting &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyEmailState.waiting(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyEmailWaitingCopyWith<$Res>
    implements $VerifyEmailStateCopyWith<$Res> {
  factory $VerifyEmailWaitingCopyWith(
    VerifyEmailWaiting value,
    $Res Function(VerifyEmailWaiting) _then,
  ) = _$VerifyEmailWaitingCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyEmailWaitingCopyWithImpl<$Res>
    implements $VerifyEmailWaitingCopyWith<$Res> {
  _$VerifyEmailWaitingCopyWithImpl(this._self, this._then);

  final VerifyEmailWaiting _self;
  final $Res Function(VerifyEmailWaiting) _then;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyEmailWaiting(
        null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyEmailVerifying extends VerifyEmailState {
  const VerifyEmailVerifying({this.secondsRemaining = 0}) : super._();

  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailVerifyingCopyWith<VerifyEmailVerifying> get copyWith =>
      _$VerifyEmailVerifyingCopyWithImpl<VerifyEmailVerifying>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailVerifying &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyEmailState.verifying(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyEmailVerifyingCopyWith<$Res>
    implements $VerifyEmailStateCopyWith<$Res> {
  factory $VerifyEmailVerifyingCopyWith(
    VerifyEmailVerifying value,
    $Res Function(VerifyEmailVerifying) _then,
  ) = _$VerifyEmailVerifyingCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyEmailVerifyingCopyWithImpl<$Res>
    implements $VerifyEmailVerifyingCopyWith<$Res> {
  _$VerifyEmailVerifyingCopyWithImpl(this._self, this._then);

  final VerifyEmailVerifying _self;
  final $Res Function(VerifyEmailVerifying) _then;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyEmailVerifying(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyEmailSuccess extends VerifyEmailState {
  const VerifyEmailSuccess({this.secondsRemaining = 0}) : super._();

  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailSuccessCopyWith<VerifyEmailSuccess> get copyWith =>
      _$VerifyEmailSuccessCopyWithImpl<VerifyEmailSuccess>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailSuccess &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyEmailState.success(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyEmailSuccessCopyWith<$Res>
    implements $VerifyEmailStateCopyWith<$Res> {
  factory $VerifyEmailSuccessCopyWith(
    VerifyEmailSuccess value,
    $Res Function(VerifyEmailSuccess) _then,
  ) = _$VerifyEmailSuccessCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyEmailSuccessCopyWithImpl<$Res>
    implements $VerifyEmailSuccessCopyWith<$Res> {
  _$VerifyEmailSuccessCopyWithImpl(this._self, this._then);

  final VerifyEmailSuccess _self;
  final $Res Function(VerifyEmailSuccess) _then;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyEmailSuccess(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyEmailFailure extends VerifyEmailState {
  const VerifyEmailFailure(this.message, {this.secondsRemaining = 0})
    : super._();

  final String message;
  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailFailureCopyWith<VerifyEmailFailure> get copyWith =>
      _$VerifyEmailFailureCopyWithImpl<VerifyEmailFailure>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailFailure &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, message, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyEmailState.failure(message: $message, secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyEmailFailureCopyWith<$Res>
    implements $VerifyEmailStateCopyWith<$Res> {
  factory $VerifyEmailFailureCopyWith(
    VerifyEmailFailure value,
    $Res Function(VerifyEmailFailure) _then,
  ) = _$VerifyEmailFailureCopyWithImpl;
  @override
  @useResult
  $Res call({String message, int secondsRemaining});
}

/// @nodoc
class _$VerifyEmailFailureCopyWithImpl<$Res>
    implements $VerifyEmailFailureCopyWith<$Res> {
  _$VerifyEmailFailureCopyWithImpl(this._self, this._then);

  final VerifyEmailFailure _self;
  final $Res Function(VerifyEmailFailure) _then;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? message = null, Object? secondsRemaining = null}) {
    return _then(
      VerifyEmailFailure(
        null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyEmailResending extends VerifyEmailState {
  const VerifyEmailResending({this.secondsRemaining = 0}) : super._();

  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailResendingCopyWith<VerifyEmailResending> get copyWith =>
      _$VerifyEmailResendingCopyWithImpl<VerifyEmailResending>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailResending &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyEmailState.resending(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyEmailResendingCopyWith<$Res>
    implements $VerifyEmailStateCopyWith<$Res> {
  factory $VerifyEmailResendingCopyWith(
    VerifyEmailResending value,
    $Res Function(VerifyEmailResending) _then,
  ) = _$VerifyEmailResendingCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyEmailResendingCopyWithImpl<$Res>
    implements $VerifyEmailResendingCopyWith<$Res> {
  _$VerifyEmailResendingCopyWithImpl(this._self, this._then);

  final VerifyEmailResending _self;
  final $Res Function(VerifyEmailResending) _then;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyEmailResending(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyEmailResent extends VerifyEmailState {
  const VerifyEmailResent({this.secondsRemaining = 0}) : super._();

  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailResentCopyWith<VerifyEmailResent> get copyWith =>
      _$VerifyEmailResentCopyWithImpl<VerifyEmailResent>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailResent &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyEmailState.resent(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyEmailResentCopyWith<$Res>
    implements $VerifyEmailStateCopyWith<$Res> {
  factory $VerifyEmailResentCopyWith(
    VerifyEmailResent value,
    $Res Function(VerifyEmailResent) _then,
  ) = _$VerifyEmailResentCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyEmailResentCopyWithImpl<$Res>
    implements $VerifyEmailResentCopyWith<$Res> {
  _$VerifyEmailResentCopyWithImpl(this._self, this._then);

  final VerifyEmailResent _self;
  final $Res Function(VerifyEmailResent) _then;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyEmailResent(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyEmailResendFailure extends VerifyEmailState {
  const VerifyEmailResendFailure(this.message, {this.secondsRemaining = 0})
    : super._();

  final String message;
  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyEmailResendFailureCopyWith<VerifyEmailResendFailure> get copyWith =>
      _$VerifyEmailResendFailureCopyWithImpl<VerifyEmailResendFailure>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyEmailResendFailure &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, message, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyEmailState.resendFailure(message: $message, secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyEmailResendFailureCopyWith<$Res>
    implements $VerifyEmailStateCopyWith<$Res> {
  factory $VerifyEmailResendFailureCopyWith(
    VerifyEmailResendFailure value,
    $Res Function(VerifyEmailResendFailure) _then,
  ) = _$VerifyEmailResendFailureCopyWithImpl;
  @override
  @useResult
  $Res call({String message, int secondsRemaining});
}

/// @nodoc
class _$VerifyEmailResendFailureCopyWithImpl<$Res>
    implements $VerifyEmailResendFailureCopyWith<$Res> {
  _$VerifyEmailResendFailureCopyWithImpl(this._self, this._then);

  final VerifyEmailResendFailure _self;
  final $Res Function(VerifyEmailResendFailure) _then;

  /// Create a copy of VerifyEmailState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? message = null, Object? secondsRemaining = null}) {
    return _then(
      VerifyEmailResendFailure(
        null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}
