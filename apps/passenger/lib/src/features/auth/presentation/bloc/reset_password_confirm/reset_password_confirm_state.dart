part of 'reset_password_confirm_bloc.dart';

@freezed
sealed class ResetPasswordConfirmState with _$ResetPasswordConfirmState {
  const factory ResetPasswordConfirmState.initial() =
      ResetPasswordConfirmInitial;

  const factory ResetPasswordConfirmState.loading() =
      ResetPasswordConfirmLoading;

  const factory ResetPasswordConfirmState.success() =
      ResetPasswordConfirmSuccess;

  const factory ResetPasswordConfirmState.failure(String errorMessage) =
      ResetPasswordConfirmFailure;

  const factory ResetPasswordConfirmState.codeResending() =
      ResetPasswordCodeResending;

  const factory ResetPasswordConfirmState.codeSent() = ResetPasswordCodeSent;

  const factory ResetPasswordConfirmState.codeVerifying() =
      ResetPasswordCodeVerifying;

  const factory ResetPasswordConfirmState.codeVerified() =
      ResetPasswordCodeVerified;

  const factory ResetPasswordConfirmState.codeVerificationFailure(
    String errorMessage,
  ) = ResetPasswordCodeVerificationFailure;
}
