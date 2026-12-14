part of 'verify_email_bloc.dart';

sealed class VerifyEmailState extends Equatable {
  const VerifyEmailState({this.secondsRemaining = 0});

  final int secondsRemaining;

  bool get canResend => secondsRemaining <= 0;

  @override
  List<Object?> get props => [secondsRemaining];
}

final class VerifyEmailInitial extends VerifyEmailState {
  const VerifyEmailInitial()
    : super(secondsRemaining: VerifyEmailBloc.resendCooldownSeconds);
}

final class VerifyEmailWaiting extends VerifyEmailState {
  const VerifyEmailWaiting(int secondsRemaining)
    : super(secondsRemaining: secondsRemaining);
}

final class VerifyEmailVerifying extends VerifyEmailState {
  const VerifyEmailVerifying({super.secondsRemaining});
}

final class VerifyEmailSuccess extends VerifyEmailState {
  const VerifyEmailSuccess();
}

final class VerifyEmailFailure extends VerifyEmailState {
  const VerifyEmailFailure(this.message, {super.secondsRemaining});

  final String message;

  @override
  List<Object?> get props => [message, secondsRemaining];
}

final class VerifyEmailResending extends VerifyEmailState {
  const VerifyEmailResending();
}

final class VerifyEmailResent extends VerifyEmailState {
  const VerifyEmailResent();
}

final class VerifyEmailResendFailure extends VerifyEmailState {
  const VerifyEmailResendFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
