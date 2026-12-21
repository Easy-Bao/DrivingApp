import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/auth/domain/entities/auth_credentials.dart';

part 'google_sign_in_outcome.freezed.dart';

@Freezed(toStringOverride: false)
abstract class GoogleSignUpDraft with _$GoogleSignUpDraft {
  const factory GoogleSignUpDraft({
    required String idToken,
    required String email,
    required String name,
  }) = _GoogleSignUpDraft;
}

@Freezed(toStringOverride: false)
sealed class GoogleSignInOutcome with _$GoogleSignInOutcome {
  const factory GoogleSignInOutcome.signedIn(AuthCredentials credentials) =
      GoogleSignedIn;

  const factory GoogleSignInOutcome.profileNeeded({
    required String email,
    required String name,
  }) = GoogleProfileNeeded;
}
