// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Session {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is Session);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'Session()';
  }
}

/// @nodoc
class $SessionCopyWith<$Res> {
  $SessionCopyWith(Session _, $Res Function(Session) __);
}

/// @nodoc

class _AuthenticatedSession extends Session {
  const _AuthenticatedSession({
    required this.passengerId,
    this.passengerName = '',
  }) : super._();

  final String passengerId;
  @JsonKey()
  final String passengerName;

  /// Create a copy of Session
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$AuthenticatedSessionCopyWith<_AuthenticatedSession> get copyWith =>
      __$AuthenticatedSessionCopyWithImpl<_AuthenticatedSession>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _AuthenticatedSession &&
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
    return 'Session.authenticated(passengerId: $passengerId, passengerName: $passengerName)';
  }
}

/// @nodoc
abstract mixin class _$AuthenticatedSessionCopyWith<$Res>
    implements $SessionCopyWith<$Res> {
  factory _$AuthenticatedSessionCopyWith(
    _AuthenticatedSession value,
    $Res Function(_AuthenticatedSession) _then,
  ) = __$AuthenticatedSessionCopyWithImpl;
  @useResult
  $Res call({String passengerId, String passengerName});
}

/// @nodoc
class __$AuthenticatedSessionCopyWithImpl<$Res>
    implements _$AuthenticatedSessionCopyWith<$Res> {
  __$AuthenticatedSessionCopyWithImpl(this._self, this._then);

  final _AuthenticatedSession _self;
  final $Res Function(_AuthenticatedSession) _then;

  /// Create a copy of Session
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? passengerId = null, Object? passengerName = null}) {
    return _then(
      _AuthenticatedSession(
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

class _GuestSession extends Session {
  const _GuestSession() : super._();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is _GuestSession);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'Session.guest()';
  }
}
