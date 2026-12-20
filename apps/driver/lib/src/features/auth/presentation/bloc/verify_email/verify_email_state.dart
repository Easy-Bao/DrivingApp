part of 'verify_email_bloc.dart';

@freezed
sealed class VerifyEmailState with _$VerifyEmailState {
  const factory VerifyEmailState.initial({
    @Default(VerifyEmailBloc.resendCooldownSeconds) int secondsRemaining,
  }) = VerifyEmailInitial;

  const factory VerifyEmailState.waiting(int secondsRemaining) =
      VerifyEmailWaiting;

  const factory VerifyEmailState.verifying({@Default(0) int secondsRemaining}) =
      VerifyEmailVerifying;

  const factory VerifyEmailState.success({@Default(0) int secondsRemaining}) =
      VerifyEmailSuccess;

  const factory VerifyEmailState.failure(
    String message, {
    @Default(0) int secondsRemaining,
  }) = VerifyEmailFailure;

  const factory VerifyEmailState.resending({@Default(0) int secondsRemaining}) =
      VerifyEmailResending;

  const factory VerifyEmailState.resent({@Default(0) int secondsRemaining}) =
      VerifyEmailResent;

  const factory VerifyEmailState.resendFailure(
    String message, {
    @Default(0) int secondsRemaining,
  }) = VerifyEmailResendFailure;

  const VerifyEmailState._();

  bool get canResend => secondsRemaining <= 0;
}
