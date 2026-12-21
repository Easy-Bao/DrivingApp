part of 'session_bloc.dart';

@freezed
sealed class SessionState with _$SessionState {
  const factory SessionState.loading() = SessionLoading;

  const factory SessionState.guest({@Default(false) bool wasExpired}) =
      GuestSession;

  const factory SessionState.authenticated({
    required String passengerId,
    @Default('') String passengerName,
  }) = AuthenticatedSession;

  const factory SessionState.failure(String message) = SessionFailure;

  const SessionState._();

  bool get isAuthenticated => this is AuthenticatedSession;
}
