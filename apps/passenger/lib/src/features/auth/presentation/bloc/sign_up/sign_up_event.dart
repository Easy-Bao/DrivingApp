part of 'sign_up_bloc.dart';

@Freezed(toStringOverride: false)
sealed class SignUpEvent with _$SignUpEvent {
  const factory SignUpEvent.submitted({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) = SignUpSubmitted;

  const factory SignUpEvent.googleSubmitted({
    required GoogleSignUpDraft draft,
    required String name,
    required String phone,
  }) = SignUpGoogleSubmitted;
}
