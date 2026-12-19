part of 'sign_in_bloc.dart';

sealed class const SignInState() extends Equatable {
  @override
  List<Object?> get props => [];
}

final class const SignInInitial() extends SignInState;

final class const SignInLoading({final bool viaGoogle = false})
    extends SignInState {
  @override
  List<Object?> get props => [viaGoogle];
}

final class const SignInGoogleProfileNeeded(final GoogleSignUpDraft draft)
    extends SignInState {
  @override
  List<Object?> get props => [draft];
}

final class const SignInSuccess(final AuthCredentials credentials)
    extends SignInState {
  @override
  List<Object?> get props => [credentials];
}

final class const SignInNeedsVerification(final String email)
    extends SignInState {
  @override
  List<Object?> get props => [email];
}

final class const SignInFailure(final String errorMessage) extends SignInState {
  @override
  List<Object?> get props => [errorMessage];
}
