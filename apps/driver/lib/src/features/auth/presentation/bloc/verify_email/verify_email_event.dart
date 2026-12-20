part of 'verify_email_bloc.dart';

@Freezed(toStringOverride: false)
sealed class VerifyEmailEvent with _$VerifyEmailEvent {
  const factory VerifyEmailEvent.timerStarted() = VerifyEmailTimerStarted;

  const factory VerifyEmailEvent.timerTicked(int secondsRemaining) =
      VerifyEmailTimerTicked;

  const factory VerifyEmailEvent.submitted({
    required String email,
    required String code,
  }) = VerifyEmailSubmitted;

  const factory VerifyEmailEvent.resendRequested(String email) =
      VerifyEmailResendRequested;
}
