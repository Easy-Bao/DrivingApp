// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'verify_otp_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$VerifyOtpEvent {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is VerifyOtpEvent);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc
class $VerifyOtpEventCopyWith<$Res> {
  $VerifyOtpEventCopyWith(VerifyOtpEvent _, $Res Function(VerifyOtpEvent) __);
}

/// @nodoc

class VerifyOtpTimerStarted implements VerifyOtpEvent {
  const VerifyOtpTimerStarted();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is VerifyOtpTimerStarted);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc

class VerifyOtpTimerTicked implements VerifyOtpEvent {
  const VerifyOtpTimerTicked({required this.secondsRemaining});

  final int secondsRemaining;

  /// Create a copy of VerifyOtpEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpTimerTickedCopyWith<VerifyOtpTimerTicked> get copyWith =>
      _$VerifyOtpTimerTickedCopyWithImpl<VerifyOtpTimerTicked>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpTimerTicked &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }
}

/// @nodoc
abstract mixin class $VerifyOtpTimerTickedCopyWith<$Res>
    implements $VerifyOtpEventCopyWith<$Res> {
  factory $VerifyOtpTimerTickedCopyWith(
    VerifyOtpTimerTicked value,
    $Res Function(VerifyOtpTimerTicked) _then,
  ) = _$VerifyOtpTimerTickedCopyWithImpl;
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyOtpTimerTickedCopyWithImpl<$Res>
    implements $VerifyOtpTimerTickedCopyWith<$Res> {
  _$VerifyOtpTimerTickedCopyWithImpl(this._self, this._then);

  final VerifyOtpTimerTicked _self;
  final $Res Function(VerifyOtpTimerTicked) _then;

  /// Create a copy of VerifyOtpEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyOtpTimerTicked(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyOtpSubmitted implements VerifyOtpEvent {
  const VerifyOtpSubmitted({required this.email, required this.code});

  final String email;
  final String code;

  /// Create a copy of VerifyOtpEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpSubmittedCopyWith<VerifyOtpSubmitted> get copyWith =>
      _$VerifyOtpSubmittedCopyWithImpl<VerifyOtpSubmitted>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpSubmitted &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.code, code) || other.code == code));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email, code);
  }
}

/// @nodoc
abstract mixin class $VerifyOtpSubmittedCopyWith<$Res>
    implements $VerifyOtpEventCopyWith<$Res> {
  factory $VerifyOtpSubmittedCopyWith(
    VerifyOtpSubmitted value,
    $Res Function(VerifyOtpSubmitted) _then,
  ) = _$VerifyOtpSubmittedCopyWithImpl;
  @useResult
  $Res call({String email, String code});
}

/// @nodoc
class _$VerifyOtpSubmittedCopyWithImpl<$Res>
    implements $VerifyOtpSubmittedCopyWith<$Res> {
  _$VerifyOtpSubmittedCopyWithImpl(this._self, this._then);

  final VerifyOtpSubmitted _self;
  final $Res Function(VerifyOtpSubmitted) _then;

  /// Create a copy of VerifyOtpEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? email = null, Object? code = null}) {
    return _then(
      VerifyOtpSubmitted(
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

class VerifyOtpResendRequested implements VerifyOtpEvent {
  const VerifyOtpResendRequested({required this.email});

  final String email;

  /// Create a copy of VerifyOtpEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpResendRequestedCopyWith<VerifyOtpResendRequested> get copyWith =>
      _$VerifyOtpResendRequestedCopyWithImpl<VerifyOtpResendRequested>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpResendRequested &&
            (identical(other.email, email) || other.email == email));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email);
  }
}

/// @nodoc
abstract mixin class $VerifyOtpResendRequestedCopyWith<$Res>
    implements $VerifyOtpEventCopyWith<$Res> {
  factory $VerifyOtpResendRequestedCopyWith(
    VerifyOtpResendRequested value,
    $Res Function(VerifyOtpResendRequested) _then,
  ) = _$VerifyOtpResendRequestedCopyWithImpl;
  @useResult
  $Res call({String email});
}

/// @nodoc
class _$VerifyOtpResendRequestedCopyWithImpl<$Res>
    implements $VerifyOtpResendRequestedCopyWith<$Res> {
  _$VerifyOtpResendRequestedCopyWithImpl(this._self, this._then);

  final VerifyOtpResendRequested _self;
  final $Res Function(VerifyOtpResendRequested) _then;

  /// Create a copy of VerifyOtpEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? email = null}) {
    return _then(
      VerifyOtpResendRequested(
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$VerifyOtpState {
  int get secondsRemaining;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpStateCopyWith<VerifyOtpState> get copyWith =>
      _$VerifyOtpStateCopyWithImpl<VerifyOtpState>(
        this as VerifyOtpState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as VerifyOtpState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpState &&
            (identical(other.secondsRemaining, _this.secondsRemaining) ||
                other.secondsRemaining == _this.secondsRemaining));
  }

  @override
  int get hashCode {
    final _this = this as VerifyOtpState;
    return Object.hash(runtimeType, _this.secondsRemaining);
  }

  @override
  String toString() {
    final _this = this as VerifyOtpState;
    return 'VerifyOtpState(secondsRemaining: ${_this.secondsRemaining})';
  }
}

/// @nodoc
abstract mixin class $VerifyOtpStateCopyWith<$Res> {
  factory $VerifyOtpStateCopyWith(
    VerifyOtpState value,
    $Res Function(VerifyOtpState) _then,
  ) = _$VerifyOtpStateCopyWithImpl;
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyOtpStateCopyWithImpl<$Res>
    implements $VerifyOtpStateCopyWith<$Res> {
  _$VerifyOtpStateCopyWithImpl(this._self, this._then);

  final VerifyOtpState _self;
  final $Res Function(VerifyOtpState) _then;

  /// Create a copy of VerifyOtpState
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

class VerifyOtpInitial extends VerifyOtpState {
  const VerifyOtpInitial({this.secondsRemaining = 60}) : super._();

  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpInitialCopyWith<VerifyOtpInitial> get copyWith =>
      _$VerifyOtpInitialCopyWithImpl<VerifyOtpInitial>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpInitial &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyOtpState.initial(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyOtpInitialCopyWith<$Res>
    implements $VerifyOtpStateCopyWith<$Res> {
  factory $VerifyOtpInitialCopyWith(
    VerifyOtpInitial value,
    $Res Function(VerifyOtpInitial) _then,
  ) = _$VerifyOtpInitialCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyOtpInitialCopyWithImpl<$Res>
    implements $VerifyOtpInitialCopyWith<$Res> {
  _$VerifyOtpInitialCopyWithImpl(this._self, this._then);

  final VerifyOtpInitial _self;
  final $Res Function(VerifyOtpInitial) _then;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyOtpInitial(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyOtpTimerTicking extends VerifyOtpState {
  const VerifyOtpTimerTicking(this.secondsRemaining) : super._();

  @override
  final int secondsRemaining;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpTimerTickingCopyWith<VerifyOtpTimerTicking> get copyWith =>
      _$VerifyOtpTimerTickingCopyWithImpl<VerifyOtpTimerTicking>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpTimerTicking &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyOtpState.timerTicking(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyOtpTimerTickingCopyWith<$Res>
    implements $VerifyOtpStateCopyWith<$Res> {
  factory $VerifyOtpTimerTickingCopyWith(
    VerifyOtpTimerTicking value,
    $Res Function(VerifyOtpTimerTicking) _then,
  ) = _$VerifyOtpTimerTickingCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyOtpTimerTickingCopyWithImpl<$Res>
    implements $VerifyOtpTimerTickingCopyWith<$Res> {
  _$VerifyOtpTimerTickingCopyWithImpl(this._self, this._then);

  final VerifyOtpTimerTicking _self;
  final $Res Function(VerifyOtpTimerTicking) _then;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyOtpTimerTicking(
        null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyOtpTimerExpired extends VerifyOtpState {
  const VerifyOtpTimerExpired({this.secondsRemaining = 0}) : super._();

  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpTimerExpiredCopyWith<VerifyOtpTimerExpired> get copyWith =>
      _$VerifyOtpTimerExpiredCopyWithImpl<VerifyOtpTimerExpired>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpTimerExpired &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyOtpState.timerExpired(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyOtpTimerExpiredCopyWith<$Res>
    implements $VerifyOtpStateCopyWith<$Res> {
  factory $VerifyOtpTimerExpiredCopyWith(
    VerifyOtpTimerExpired value,
    $Res Function(VerifyOtpTimerExpired) _then,
  ) = _$VerifyOtpTimerExpiredCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyOtpTimerExpiredCopyWithImpl<$Res>
    implements $VerifyOtpTimerExpiredCopyWith<$Res> {
  _$VerifyOtpTimerExpiredCopyWithImpl(this._self, this._then);

  final VerifyOtpTimerExpired _self;
  final $Res Function(VerifyOtpTimerExpired) _then;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyOtpTimerExpired(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyOtpLoading extends VerifyOtpState {
  const VerifyOtpLoading({this.secondsRemaining = 0}) : super._();

  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpLoadingCopyWith<VerifyOtpLoading> get copyWith =>
      _$VerifyOtpLoadingCopyWithImpl<VerifyOtpLoading>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpLoading &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyOtpState.loading(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyOtpLoadingCopyWith<$Res>
    implements $VerifyOtpStateCopyWith<$Res> {
  factory $VerifyOtpLoadingCopyWith(
    VerifyOtpLoading value,
    $Res Function(VerifyOtpLoading) _then,
  ) = _$VerifyOtpLoadingCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyOtpLoadingCopyWithImpl<$Res>
    implements $VerifyOtpLoadingCopyWith<$Res> {
  _$VerifyOtpLoadingCopyWithImpl(this._self, this._then);

  final VerifyOtpLoading _self;
  final $Res Function(VerifyOtpLoading) _then;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyOtpLoading(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyOtpSuccess extends VerifyOtpState {
  const VerifyOtpSuccess({this.secondsRemaining = 0}) : super._();

  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpSuccessCopyWith<VerifyOtpSuccess> get copyWith =>
      _$VerifyOtpSuccessCopyWithImpl<VerifyOtpSuccess>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpSuccess &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyOtpState.success(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyOtpSuccessCopyWith<$Res>
    implements $VerifyOtpStateCopyWith<$Res> {
  factory $VerifyOtpSuccessCopyWith(
    VerifyOtpSuccess value,
    $Res Function(VerifyOtpSuccess) _then,
  ) = _$VerifyOtpSuccessCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyOtpSuccessCopyWithImpl<$Res>
    implements $VerifyOtpSuccessCopyWith<$Res> {
  _$VerifyOtpSuccessCopyWithImpl(this._self, this._then);

  final VerifyOtpSuccess _self;
  final $Res Function(VerifyOtpSuccess) _then;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyOtpSuccess(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyOtpFailure extends VerifyOtpState {
  const VerifyOtpFailure(this.errorMessage, {this.secondsRemaining = 0})
    : super._();

  final String errorMessage;
  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpFailureCopyWith<VerifyOtpFailure> get copyWith =>
      _$VerifyOtpFailureCopyWithImpl<VerifyOtpFailure>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpFailure &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage) &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, errorMessage, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyOtpState.failure(errorMessage: $errorMessage, secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyOtpFailureCopyWith<$Res>
    implements $VerifyOtpStateCopyWith<$Res> {
  factory $VerifyOtpFailureCopyWith(
    VerifyOtpFailure value,
    $Res Function(VerifyOtpFailure) _then,
  ) = _$VerifyOtpFailureCopyWithImpl;
  @override
  @useResult
  $Res call({String errorMessage, int secondsRemaining});
}

/// @nodoc
class _$VerifyOtpFailureCopyWithImpl<$Res>
    implements $VerifyOtpFailureCopyWith<$Res> {
  _$VerifyOtpFailureCopyWithImpl(this._self, this._then);

  final VerifyOtpFailure _self;
  final $Res Function(VerifyOtpFailure) _then;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? errorMessage = null, Object? secondsRemaining = null}) {
    return _then(
      VerifyOtpFailure(
        null == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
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

class VerifyOtpResending extends VerifyOtpState {
  const VerifyOtpResending({this.secondsRemaining = 0}) : super._();

  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpResendingCopyWith<VerifyOtpResending> get copyWith =>
      _$VerifyOtpResendingCopyWithImpl<VerifyOtpResending>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpResending &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyOtpState.resending(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyOtpResendingCopyWith<$Res>
    implements $VerifyOtpStateCopyWith<$Res> {
  factory $VerifyOtpResendingCopyWith(
    VerifyOtpResending value,
    $Res Function(VerifyOtpResending) _then,
  ) = _$VerifyOtpResendingCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyOtpResendingCopyWithImpl<$Res>
    implements $VerifyOtpResendingCopyWith<$Res> {
  _$VerifyOtpResendingCopyWithImpl(this._self, this._then);

  final VerifyOtpResending _self;
  final $Res Function(VerifyOtpResending) _then;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyOtpResending(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyOtpResent extends VerifyOtpState {
  const VerifyOtpResent({this.secondsRemaining = 0}) : super._();

  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpResentCopyWith<VerifyOtpResent> get copyWith =>
      _$VerifyOtpResentCopyWithImpl<VerifyOtpResent>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpResent &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyOtpState.resent(secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyOtpResentCopyWith<$Res>
    implements $VerifyOtpStateCopyWith<$Res> {
  factory $VerifyOtpResentCopyWith(
    VerifyOtpResent value,
    $Res Function(VerifyOtpResent) _then,
  ) = _$VerifyOtpResentCopyWithImpl;
  @override
  @useResult
  $Res call({int secondsRemaining});
}

/// @nodoc
class _$VerifyOtpResentCopyWithImpl<$Res>
    implements $VerifyOtpResentCopyWith<$Res> {
  _$VerifyOtpResentCopyWithImpl(this._self, this._then);

  final VerifyOtpResent _self;
  final $Res Function(VerifyOtpResent) _then;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? secondsRemaining = null}) {
    return _then(
      VerifyOtpResent(
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class VerifyOtpResendFailure extends VerifyOtpState {
  const VerifyOtpResendFailure(this.errorMessage, {this.secondsRemaining = 0})
    : super._();

  final String errorMessage;
  @override
  @JsonKey()
  final int secondsRemaining;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VerifyOtpResendFailureCopyWith<VerifyOtpResendFailure> get copyWith =>
      _$VerifyOtpResendFailureCopyWithImpl<VerifyOtpResendFailure>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VerifyOtpResendFailure &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage) &&
            (identical(other.secondsRemaining, secondsRemaining) ||
                other.secondsRemaining == secondsRemaining));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, errorMessage, secondsRemaining);
  }

  @override
  String toString() {
    return 'VerifyOtpState.resendFailure(errorMessage: $errorMessage, secondsRemaining: $secondsRemaining)';
  }
}

/// @nodoc
abstract mixin class $VerifyOtpResendFailureCopyWith<$Res>
    implements $VerifyOtpStateCopyWith<$Res> {
  factory $VerifyOtpResendFailureCopyWith(
    VerifyOtpResendFailure value,
    $Res Function(VerifyOtpResendFailure) _then,
  ) = _$VerifyOtpResendFailureCopyWithImpl;
  @override
  @useResult
  $Res call({String errorMessage, int secondsRemaining});
}

/// @nodoc
class _$VerifyOtpResendFailureCopyWithImpl<$Res>
    implements $VerifyOtpResendFailureCopyWith<$Res> {
  _$VerifyOtpResendFailureCopyWithImpl(this._self, this._then);

  final VerifyOtpResendFailure _self;
  final $Res Function(VerifyOtpResendFailure) _then;

  /// Create a copy of VerifyOtpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? errorMessage = null, Object? secondsRemaining = null}) {
    return _then(
      VerifyOtpResendFailure(
        null == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String,
        secondsRemaining: null == secondsRemaining
            ? _self.secondsRemaining
            : secondsRemaining // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}
