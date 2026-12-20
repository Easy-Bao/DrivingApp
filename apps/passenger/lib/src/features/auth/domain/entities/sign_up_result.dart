import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/auth/domain/entities/auth_credentials.dart';

part 'sign_up_result.freezed.dart';

@Freezed(toStringOverride: false)
sealed class SignUpResult with _$SignUpResult {
  const factory SignUpResult.verificationRequired({required String email}) =
      SignUpVerificationRequired;

  const factory SignUpResult.authenticated(AuthCredentials credentials) =
      SignUpAuthenticated;
}
