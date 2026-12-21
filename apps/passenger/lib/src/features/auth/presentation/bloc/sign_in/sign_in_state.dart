part of 'sign_in_bloc.dart';

@Freezed(toStringOverride: false)
sealed class SignInState with _$SignInState {
  const factory SignInState.initial() = SignInInitial;

  const factory SignInState.loading({@Default(false) bool viaGoogle}) =
      SignInLoading;

  const factory SignInState.googleProfileNeeded(GoogleSignUpDraft draft) =
      SignInGoogleProfileNeeded;

  const factory SignInState.success(AuthCredentials credentials) =
      SignInSuccess;

  const factory SignInState.needsVerification(String email) =
      SignInNeedsVerification;

  const factory SignInState.failure(String errorMessage) = SignInFailure;
}
