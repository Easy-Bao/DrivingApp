part of 'verify_otp_bloc.dart';

@Freezed(toStringOverride: false)
sealed class VerifyOtpEvent with _$VerifyOtpEvent {
  const factory VerifyOtpEvent.timerStarted() = VerifyOtpTimerStarted;

  const factory VerifyOtpEvent.timerTicked({required int secondsRemaining}) =
      VerifyOtpTimerTicked;

  const factory VerifyOtpEvent.submitted({
    required String email,
    required String code,
  }) = VerifyOtpSubmitted;

  const factory VerifyOtpEvent.resendRequested({required String email}) =
      VerifyOtpResendRequested;
}
