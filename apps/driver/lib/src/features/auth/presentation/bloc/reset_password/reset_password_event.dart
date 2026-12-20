import 'package:freezed_annotation/freezed_annotation.dart';

part 'reset_password_event.freezed.dart';

@Freezed(toStringOverride: false)
sealed class ResetPasswordEvent with _$ResetPasswordEvent {
  const factory ResetPasswordEvent.submitted({
    required String email,
    required String code,
    required String newPassword,
  }) = ResetPasswordSubmitted;

  const factory ResetPasswordEvent.codeRequested(String email) =
      ResetPasswordCodeRequested;

  const factory ResetPasswordEvent.codeVerifyRequested({
    required String email,
    required String code,
  }) = ResetPasswordCodeVerifyRequested;

  const factory ResetPasswordEvent.codeVerificationReset() =
      ResetPasswordCodeVerificationReset;
}
