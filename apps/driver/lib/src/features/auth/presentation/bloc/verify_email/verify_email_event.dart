part of 'verify_email_bloc.dart';

sealed class const VerifyEmailEvent() extends Equatable {
  @override
  List<Object?> get props => [];
}

final class const VerifyEmailTimerStarted() extends VerifyEmailEvent;

final class const VerifyEmailTimerTicked(final int secondsRemaining)
    extends VerifyEmailEvent {
  @override
  List<Object?> get props => [secondsRemaining];
}

final class const VerifyEmailSubmitted({
  required final String email,
  required final String code,
}) extends VerifyEmailEvent {
  @override
  List<Object?> get props => [email, code];
}

final class const VerifyEmailResendRequested(final String email)
    extends VerifyEmailEvent {
  @override
  List<Object?> get props => [email];
}
