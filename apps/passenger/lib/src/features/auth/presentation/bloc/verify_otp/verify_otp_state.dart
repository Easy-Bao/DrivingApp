part of 'verify_otp_bloc.dart';

@freezed
sealed class VerifyOtpState with _$VerifyOtpState {
  const factory VerifyOtpState.initial({@Default(60) int secondsRemaining}) =
      VerifyOtpInitial;

  const factory VerifyOtpState.timerTicking(int secondsRemaining) =
      VerifyOtpTimerTicking;

  const factory VerifyOtpState.timerExpired({
    @Default(0) int secondsRemaining,
  }) = VerifyOtpTimerExpired;

  const factory VerifyOtpState.loading({@Default(0) int secondsRemaining}) =
      VerifyOtpLoading;

  const factory VerifyOtpState.success({@Default(0) int secondsRemaining}) =
      VerifyOtpSuccess;

  const factory VerifyOtpState.failure(
    String errorMessage, {
    @Default(0) int secondsRemaining,
  }) = VerifyOtpFailure;

  const factory VerifyOtpState.resending({@Default(0) int secondsRemaining}) =
      VerifyOtpResending;

  const factory VerifyOtpState.resent({@Default(0) int secondsRemaining}) =
      VerifyOtpResent;

  const factory VerifyOtpState.resendFailure(
    String errorMessage, {
    @Default(0) int secondsRemaining,
  }) = VerifyOtpResendFailure;

  const VerifyOtpState._();

  bool get canResend => secondsRemaining <= 0;
}
