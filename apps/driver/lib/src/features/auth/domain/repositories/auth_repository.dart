import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:foundation/foundation.dart';

abstract interface class AuthRepository {
  Future<Result<AuthCredentials, Failure>> authenticate({
    required String email,
    required String password,
  });

  Future<Result<AuthCredentials, Failure>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String vehicleType,
    required String plateNumber,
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
