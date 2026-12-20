import 'package:freezed_annotation/freezed_annotation.dart';

part 'reset_password_state.freezed.dart';

@freezed
sealed class ResetPasswordState with _$ResetPasswordState {
  const factory ResetPasswordState.initial() = ResetPasswordInitial;

  const factory ResetPasswordState.loading() = ResetPasswordLoading;

  const factory ResetPasswordState.success() = ResetPasswordSuccess;

  const factory ResetPasswordState.failure(String errorMessage) =
      ResetPasswordFailure;

  const factory ResetPasswordState.resending() = ResetPasswordResending;

  const factory ResetPasswordState.codeSent() = ResetPasswordCodeSent;

  const factory ResetPasswordState.resendFailure(String errorMessage) =
      ResetPasswordResendFailure;

  const factory ResetPasswordState.codeVerifying() = ResetPasswordCodeVerifying;

  const factory ResetPasswordState.codeVerified() = ResetPasswordCodeVerified;

  const factory ResetPasswordState.codeVerificationFailure(
    String errorMessage,
  ) = ResetPasswordCodeVerificationFailure;
}
