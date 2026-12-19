import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:driver/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:driver/src/features/auth/domain/entities/sign_up_result.dart';
import 'package:foundation/foundation.dart';

abstract interface class AuthRepository {
  Future<Result<AuthCredentials, Failure>> authenticate({
    required String email,
    required String password,
    bool rememberMe = false,
  });

  Future<Result<GoogleSignInOutcome, Failure>> signInWithGoogle({
    required String idToken,
    String? name,
    String? phone,
    String? vehicleType,
    String? plateNumber,
  });

  Future<Result<SignUpResult, Failure>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String vehicleType,
    required String plateNumber,
  });

  Future<Result<AuthCredentials, Failure>> verifyEmailCode({
    required String email,
    required String code,
  });

  Future<Result<void, Failure>> requestVerificationCode({
    required String email,
  });

  Future<Result<void, Failure>> resetPassword({required String email});

  Future<Result<void, Failure>> verifyResetOtp({
    required String email,
    required String code,
  });

  Future<Result<void, Failure>> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  });
}
