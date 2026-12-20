// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SessionEvent {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SessionEvent);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'SessionEvent()';
  }
}

/// @nodoc
class $SessionEventCopyWith<$Res> {
  $SessionEventCopyWith(SessionEvent _, $Res Function(SessionEvent) __);
}

/// @nodoc

class SessionStarted implements SessionEvent {
  const SessionStarted();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SessionStarted);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'SessionEvent.started()';
  }
}

/// @nodoc

class SessionAuthenticatedRequested implements SessionEvent {
  const SessionAuthenticatedRequested({
    required this.passengerId,
    this.passengerName = '',
  });

  final String passengerId;
  @JsonKey()
  final String passengerName;

  /// Create a copy of SessionEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SessionAuthenticatedRequestedCopyWith<SessionAuthenticatedRequested>
  get copyWith =>
      _$SessionAuthenticatedRequestedCopyWithImpl<
        SessionAuthenticatedRequested
      >(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SessionAuthenticatedRequested &&
            (identical(other.passengerId, passengerId) ||
                other.passengerId == passengerId) &&
            (identical(other.passengerName, passengerName) ||
                other.passengerName == passengerName));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, passengerId, passengerName);
  }

  @override
  String toString() {
    return 'SessionEvent.authenticatedRequested(passengerId: $passengerId, passengerName: $passengerName)';
  }
}

/// @nodoc
abstract mixin class $SessionAuthenticatedRequestedCopyWith<$Res>
    implements $SessionEventCopyWith<$Res> {
  factory $SessionAuthenticatedRequestedCopyWith(
    SessionAuthenticatedRequested value,
    $Res Function(SessionAuthenticatedRequested) _then,
  ) = _$SessionAuthenticatedRequestedCopyWithImpl;
  @useResult
  $Res call({String passengerId, String passengerName});
}

/// @nodoc
class _$SessionAuthenticatedRequestedCopyWithImpl<$Res>
    implements $SessionAuthenticatedRequestedCopyWith<$Res> {
  _$SessionAuthenticatedRequestedCopyWithImpl(this._self, this._then);

  final SessionAuthenticatedRequested _self;
  final $Res Function(SessionAuthenticatedRequested) _then;

  /// Create a copy of SessionEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? passengerId = null, Object? passengerName = null}) {
    return _then(
      SessionAuthenticatedRequested(
        passengerId: null == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerName: null == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class SessionGuestRequested implements SessionEvent {
  const SessionGuestRequested({this.expired = false});

  @JsonKey()
  final bool expired;

  /// Create a copy of SessionEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SessionGuestRequestedCopyWith<SessionGuestRequested> get copyWith =>
      _$SessionGuestRequestedCopyWithImpl<SessionGuestRequested>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SessionGuestRequested &&
            (identical(other.expired, expired) || other.expired == expired));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, expired);
  }

  @override
  String toString() {
    return 'SessionEvent.guestRequested(expired: $expired)';
  }
}

/// @nodoc
abstract mixin class $SessionGuestRequestedCopyWith<$Res>
    implements $SessionEventCopyWith<$Res> {
  factory $SessionGuestRequestedCopyWith(
    SessionGuestRequested value,
    $Res Function(SessionGuestRequested) _then,
  ) = _$SessionGuestRequestedCopyWithImpl;
  @useResult
  $Res call({bool expired});
}

/// @nodoc
class _$SessionGuestRequestedCopyWithImpl<$Res>
    implements $SessionGuestRequestedCopyWith<$Res> {
  _$SessionGuestRequestedCopyWithImpl(this._self, this._then);

  final SessionGuestRequested _self;
  final $Res Function(SessionGuestRequested) _then;

  /// Create a copy of SessionEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? expired = null}) {
    return _then(
      SessionGuestRequested(
        expired: null == expired
            ? _self.expired
            : expired // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class SessionLogoutRequested implements SessionEvent {
  const SessionLogoutRequested();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SessionLogoutRequested);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'SessionEvent.logoutRequested()';
  }
}

/// @nodoc
mixin _$SessionState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SessionState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'SessionState()';
  }
}

/// @nodoc
class $SessionStateCopyWith<$Res> {
  $SessionStateCopyWith(SessionState _, $Res Function(SessionState) __);
}

/// @nodoc

class SessionLoading extends SessionState {
  const SessionLoading() : super._();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is SessionLoading);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'SessionState.loading()';
  }
}

/// @nodoc

class GuestSession extends SessionState {
  const GuestSession({this.wasExpired = false}) : super._();

  @JsonKey()
  final bool wasExpired;

  /// Create a copy of SessionState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $GuestSessionCopyWith<GuestSession> get copyWith =>
      _$GuestSessionCopyWithImpl<GuestSession>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is GuestSession &&
            (identical(other.wasExpired, wasExpired) ||
                other.wasExpired == wasExpired));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, wasExpired);
  }

  @override
  String toString() {
    return 'SessionState.guest(wasExpired: $wasExpired)';
  }
}

/// @nodoc
abstract mixin class $GuestSessionCopyWith<$Res>
    implements $SessionStateCopyWith<$Res> {
  factory $GuestSessionCopyWith(
    GuestSession value,
    $Res Function(GuestSession) _then,
  ) = _$GuestSessionCopyWithImpl;
  @useResult
  $Res call({bool wasExpired});
}

/// @nodoc
class _$GuestSessionCopyWithImpl<$Res> implements $GuestSessionCopyWith<$Res> {
  _$GuestSessionCopyWithImpl(this._self, this._then);

  final GuestSession _self;
  final $Res Function(GuestSession) _then;

  /// Create a copy of SessionState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? wasExpired = null}) {
    return _then(
      GuestSession(
        wasExpired: null == wasExpired
            ? _self.wasExpired
            : wasExpired // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class AuthenticatedSession extends SessionState {
  const AuthenticatedSession({
    required this.passengerId,
    this.passengerName = '',
  }) : super._();

  final String passengerId;
  @JsonKey()
  final String passengerName;

  /// Create a copy of SessionState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AuthenticatedSessionCopyWith<AuthenticatedSession> get copyWith =>
      _$AuthenticatedSessionCopyWithImpl<AuthenticatedSession>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AuthenticatedSession &&
            (identical(other.passengerId, passengerId) ||
                other.passengerId == passengerId) &&
            (identical(other.passengerName, passengerName) ||
                other.passengerName == passengerName));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, passengerId, passengerName);
  }

  @override
  String toString() {
    return 'SessionState.authenticated(passengerId: $passengerId, passengerName: $passengerName)';
  }
}

/// @nodoc
abstract mixin class $AuthenticatedSessionCopyWith<$Res>
    implements $SessionStateCopyWith<$Res> {
  factory $AuthenticatedSessionCopyWith(
    AuthenticatedSession value,
    $Res Function(AuthenticatedSession) _then,
  ) = _$AuthenticatedSessionCopyWithImpl;
  @useResult
  $Res call({String passengerId, String passengerName});
}

/// @nodoc
class _$AuthenticatedSessionCopyWithImpl<$Res>
    implements $AuthenticatedSessionCopyWith<$Res> {
  _$AuthenticatedSessionCopyWithImpl(this._self, this._then);

  final AuthenticatedSession _self;
  final $Res Function(AuthenticatedSession) _then;

  /// Create a copy of SessionState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? passengerId = null, Object? passengerName = null}) {
    return _then(
      AuthenticatedSession(
        passengerId: null == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerName: null == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class SessionFailure extends SessionState {
  const SessionFailure(this.message) : super._();

  final String message;

  /// Create a copy of SessionState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SessionFailureCopyWith<SessionFailure> get copyWith =>
      _$SessionFailureCopyWithImpl<SessionFailure>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SessionFailure &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, message);
  }

  @override
  String toString() {
    return 'SessionState.failure(message: $message)';
  }
}

/// @nodoc
abstract mixin class $SessionFailureCopyWith<$Res>
    implements $SessionStateCopyWith<$Res> {
  factory $SessionFailureCopyWith(
    SessionFailure value,
    $Res Function(SessionFailure) _then,
  ) = _$SessionFailureCopyWithImpl;
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$SessionFailureCopyWithImpl<$Res>
    implements $SessionFailureCopyWith<$Res> {
  _$SessionFailureCopyWithImpl(this._self, this._then);

  final SessionFailure _self;
  final $Res Function(SessionFailure) _then;

  /// Create a copy of SessionState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? message = null}) {
    return _then(
      SessionFailure(
        null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
