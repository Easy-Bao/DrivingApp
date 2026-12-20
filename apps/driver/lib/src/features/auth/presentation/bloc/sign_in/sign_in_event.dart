import 'package:freezed_annotation/freezed_annotation.dart';

part 'sign_in_event.freezed.dart';

@Freezed(toStringOverride: false)
sealed class SignInEvent with _$SignInEvent {
  const factory SignInEvent.submitted({
    required String email,
    required String password,
    @Default(false) bool rememberMe,
  }) = SignInSubmitted;

  const factory SignInEvent.withGoogleRequested() = SignInWithGoogleRequested;
}
