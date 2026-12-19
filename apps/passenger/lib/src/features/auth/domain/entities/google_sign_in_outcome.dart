import 'package:equatable/equatable.dart';
import 'package:passenger/src/features/auth/domain/entities/auth_credentials.dart';

final class const GoogleSignUpDraft({
  required final String idToken,
  required final String email,
  required final String name,
}) extends Equatable {
  @override
  List<Object?> get props => [idToken, email, name];
}

sealed class const GoogleSignInOutcome() extends Equatable;

final class const GoogleSignedIn(final AuthCredentials credentials)
    extends GoogleSignInOutcome {
  @override
  List<Object?> get props => [credentials];
}

final class const GoogleProfileNeeded({
  required final String email,
  required final String name,
}) extends GoogleSignInOutcome {
  @override
  List<Object?> get props => [email, name];
}
