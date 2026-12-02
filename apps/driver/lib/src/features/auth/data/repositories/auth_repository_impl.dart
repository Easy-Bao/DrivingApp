import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/session/storage_keys.dart';
import 'package:driver/src/features/auth/data/datasources/auth_endpoints.dart';
import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:foundation/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class AuthRepositoryImpl({
  required this._remoteDataSource,
  required this._secureSessionService,
  this._preferences,
}) implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final SessionStore _secureSessionService;
  final SharedPreferences? _preferences;

  @override
  Future<Result<AuthCredentials, Failure>> authenticate({
    required String email,
    required String password,
  }) async {
    try {
      final responseData = await _remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: {'email': email, 'password': password, 'role': 'driver'},
      );

      final authenticationData =
          (responseData['data'] as Map<String, dynamic>?) ?? responseData;
      final token = _stringValue(authenticationData['token']);
      final driverData =
          authenticationData['driver'] ?? authenticationData['user'];
      if (driverData is! Map) {
        throw const DataParsingException(
          message: 'Authentication response did not contain a driver.',
        );
      }
      final driver = Map<String, dynamic>.from(driverData);
      // Availability endpoints are authorized with the user ID from the JWT.
      // Older profile-shaped login responses also contained a separate
      // profile ID, so prefer the account ID when either shape is returned.
      final driverId = _firstNonEmptyString([
        driver['userId'],
        driver['user_id'],
        driver['id'],
      ]);
      final driverName = _stringValue(driver['name']);
      final driverPhone = _firstNonEmptyString([
        driver['phone'],
        driver['phoneNumber'],
        driver['phone_number'],
      ]);
      final driverEmail = _stringValue(driver['email']);
      final vehicleType = _firstNonEmptyString([
        driver['vehicleType'],
        driver['vehicle_type'],
      ]);
      final plateNumber = _firstNonEmptyString([
        driver['plateNumber'],
        driver['plate_number'],
      ]);
      final rating = (driver['rating'] as num?)?.toDouble() ?? 0.0;

      final refreshToken = _stringValue(authenticationData['refreshToken']);
      if (token.isEmpty || driverId.isEmpty || refreshToken.isEmpty) {
        throw const DataParsingException(
          message:
              'Authentication response did not contain a complete session.',
        );
      }

      await _secureSessionService.saveToken(token);
      await _secureSessionService.saveRefreshToken(refreshToken);
      await _secureSessionService.saveDriverId(driverId);

      final prefs = _preferences ?? await SharedPreferences.getInstance();
      await prefs.setString(StorageKeys.driverId, driverId);
      await prefs.setString(StorageKeys.driverName, driverName);
      await prefs.setString(StorageKeys.driverPhone, driverPhone);
      await prefs.setString(StorageKeys.driverEmail, driverEmail);
      await prefs.setString(StorageKeys.vehicleType, vehicleType);
      await prefs.setString(StorageKeys.plateNumber, plateNumber);
      await prefs.setString(
        StorageKeys.rating,
        rating > 0 ? rating.toStringAsFixed(1) : '—',
      );

      final credentials = AuthCredentials(
        driverId: driverId,
        driverName: driverName,
        driverEmail: driverEmail,
        vehicleType: vehicleType,
        plateNumber: plateNumber,
        rating: rating,
        token: token,
        refreshToken: refreshToken,
      );

      return Ok(credentials);
    } on ServerException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        return const Err(InvalidCredentialsFailure());
      }
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to sign in right now. Please try again.',
        ),
      );
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to sign in right now. Please try again.',
        ),
      );
    }
  }

  String _stringValue(Object? value) => value?.toString() ?? '';

  String _firstNonEmptyString(Iterable<Object?> values) {
    for (final value in values) {
      final stringValue = _stringValue(value);
      if (stringValue.isNotEmpty) return stringValue;
    }
    return '';
  }

  @override
  Future<Result<void, Failure>> resetPassword({required String email}) async {
    try {
      final responseBody = await _remoteDataSource.postJson(
        AccountAuthEndpoints.forgotPassword,
        requestBody: {'email': email},
      );
      if (responseBody['success'] != true) {
        return const Err(
          ServerFailure(
            "Couldn't send the verification code. Check your email and try again.",
          ),
        );
      }
      return const Ok(null);
    } catch (error) {
      final failure = FailureMapper.fromException(
        error,
        serverMessage: 'Failed to send verification code. Please try again.',
        validationMessage: 'Enter a valid email address.',
      );
      if (failure is ValidationFailure) {
        return const Err(InvalidEmailFailure());
      }
      return Err(failure);
    }
  }

  @override
  Future<Result<void, Failure>> verifyResetOtp({
    required String email,
    required String code,
  }) async {
    try {
      final responseBody = await _remoteDataSource.postJson(
        AccountAuthEndpoints.verifyResetOtp,
        requestBody: {'email': email, 'code': code},
      );
      if (responseBody['success'] != true) {
        return const Err(InvalidVerificationCodeFailure());
      }
      return const Ok(null);
    } catch (error) {
      final failure = FailureMapper.fromException(
        error,
        serverMessage: "Couldn't verify your code. Try again.",
        validationMessage:
            'That verification code is invalid or expired. Try again.',
      );
      if (failure is ValidationFailure) {
        return const Err(InvalidVerificationCodeFailure());
      }
      return Err(failure);
    }
  }

  @override
  Future<Result<void, Failure>> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      final responseBody = await _remoteDataSource.postJson(
        AccountAuthEndpoints.resetPassword,
        requestBody: {'email': email, 'code': code, 'newPassword': newPassword},
      );
      if (responseBody['success'] != true) {
        return const Err(
          ServerFailure('Unable to reset your password. Try again.'),
        );
      }
      return const Ok(null);
    } catch (error) {
      final failure = FailureMapper.fromException(
        error,
        serverMessage: 'Unable to reset your password. Try again.',
        validationMessage: 'That verification code is invalid or expired. Request a new code and try again.',
      );
      if (failure is ValidationFailure) {
        return const Err(
          InvalidVerificationCodeFailure(
            'That verification code is invalid or expired. Request a new code and try again.',
          ),
        );
      }
      return Err(failure);
    }
  }
}
