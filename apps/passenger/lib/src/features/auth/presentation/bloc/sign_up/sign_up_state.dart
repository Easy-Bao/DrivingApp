part of 'sign_up_bloc.dart';

@Freezed(toStringOverride: false)
sealed class SignUpState with _$SignUpState {
  const factory SignUpState.initial() = SignUpInitial;

  const factory SignUpState.loading() = SignUpLoading;

  const factory SignUpState.needsVerification(String email) =
      SignUpNeedsVerification;

  const factory SignUpState.success(AuthCredentials credentials) =
      SignUpSuccess;

  const factory SignUpState.failure(String errorMessage) = SignUpFailure;
}
