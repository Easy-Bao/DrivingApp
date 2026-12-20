part of 'reset_password_confirm_bloc.dart';

@Freezed(toStringOverride: false)
sealed class ResetPasswordConfirmEvent with _$ResetPasswordConfirmEvent {
  const factory ResetPasswordConfirmEvent.submitted({
    required String email,
    required String code,
    required String newPassword,
  }) = ResetPasswordConfirmSubmitted;

  const factory ResetPasswordConfirmEvent.codeRequested(String email) =
      ResetPasswordCodeRequested;

  const factory ResetPasswordConfirmEvent.codeVerifyRequested({
    required String email,
    required String code,
  }) = ResetPasswordCodeVerifyRequested;

  const factory ResetPasswordConfirmEvent.codeVerificationReset() =
      ResetPasswordCodeVerificationReset;
}
