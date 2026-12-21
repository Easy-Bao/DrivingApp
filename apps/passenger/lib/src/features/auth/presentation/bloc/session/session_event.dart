part of 'session_bloc.dart';

@freezed
sealed class SessionEvent with _$SessionEvent {
  const factory SessionEvent.started() = SessionStarted;

  const factory SessionEvent.authenticatedRequested({
    required String passengerId,
    @Default('') String passengerName,
  }) = SessionAuthenticatedRequested;

  const factory SessionEvent.guestRequested({@Default(false) bool expired}) =
      SessionGuestRequested;

  const factory SessionEvent.logoutRequested() = SessionLogoutRequested;
}
