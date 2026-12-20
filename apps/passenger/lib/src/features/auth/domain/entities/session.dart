import 'package:freezed_annotation/freezed_annotation.dart';

part 'session.freezed.dart';

enum SessionMode { guest, authenticated }

@freezed
sealed class Session with _$Session {
  const factory Session.authenticated({
    required String passengerId,
    @Default('') String passengerName,
  }) = _AuthenticatedSession;

  const factory Session.guest() = _GuestSession;

  const Session._();

  SessionMode get mode => switch (this) {
    _AuthenticatedSession() => SessionMode.authenticated,
    _GuestSession() => SessionMode.guest,
  };

  String? get passengerId => null;

  String get passengerName => '';

  bool get isAuthenticated =>
      mode == SessionMode.authenticated &&
      (passengerId?.trim().isNotEmpty ?? false);
}
