import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:equatable/equatable.dart';

sealed class const SignUpResult() extends Equatable;

final class const SignUpVerificationRequired({required final String email})
    extends SignUpResult {
  @override
  List<Object?> get props => [email];
}

final class const SignUpAuthenticated(final AuthCredentials credentials)
    extends SignUpResult {
  @override
  List<Object?> get props => [credentials];
}
