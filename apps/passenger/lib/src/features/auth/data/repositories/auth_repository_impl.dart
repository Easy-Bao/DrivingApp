import 'package:foundation/foundation.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/session/storage_keys.dart';
import 'package:passenger/src/features/auth/data/datasources/auth_endpoints.dart';
import 'package:passenger/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:passenger/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:passenger/src/features/auth/domain/entities/sign_up_result.dart';
import 'package:passenger/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _signInFailed = 'Could not sign in. Try again.';
const _signUpFailed = 'Could not create your account. Try again.';
const _signUpInvalid = 'Check your registration details and try again.';
const _verifyFailed = 'Could not verify your code. Try again.';
const _googleFailed = 'Google sign-in failed. Try again.';
const _googleUnavailable = 'Google sign-in is unavailable right now.';
const _driverAccount =
    'This email belongs to a driver account. Use the driver app.';
const _phoneRegistered = 'This phone number is already registered.';
const _accountSuspended = 'This account is suspended.';
const _resendFailed = 'Could not send a new code. Try again.';
const _resetRequestFailed =
    'Could not send the reset code. Check your email and try again.';
const _resetFailed = 'Could not reset your password. Try again.';
const _expiredResetCode =
    'That verification code is invalid or expired. Request a new code and try again.';

final class AuthRepositoryImpl({
  required this._remoteDataSource,
  required this._secureSessionService,
  required this._preferences,
}) implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final SessionStore _secureSessionService;
  final SharedPreferences _preferences;

  @override
  Future<Result<AuthCredentials, Failure>> authenticate({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    try {
      final response = await _remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: {
          'email': email,
          'password': password,
          'role': 'passenger',
        },
      );
      if (_needsVerification(response)) {
        await _secureSessionService.clearAll();
        await _secureSessionService.configurePersistence(
          rememberMe: rememberMe,
        );
        return Ok(
          AuthCredentials(
            passengerId: '',
            passengerName: '',
            passengerEmail: _responseEmail(response, fallback: email),
            passengerPhone: '',
            token: '',
            needsVerification: true,
          ),
        );
      }
      final credentials = _credentialsFrom(response, fallbackEmail: email);
      await _secureSessionService.configurePersistence(rememberMe: rememberMe);
      await _persistSession(credentials);
      return Ok(credentials);
    } catch (error) {
      if (error case ServerException(statusCode: 401)) {
        return const Err(InvalidCredentialsFailure());
      }
      if (error case ServerException(statusCode: 403)) {
        return const Err(BusinessRuleFailure(_accountSuspended));
      }
      return Err(
        FailureMapper.fromException(error, serverMessage: _signInFailed),
      );
    }
  }

  @override
  Future<Result<GoogleSignInOutcome, Failure>> signInWithGoogle({
    required String idToken,
    String? name,
    String? phone,
  }) async {
    final completingProfile = phone != null;
    try {
      final response = await _remoteDataSource.postData(
        AuthEndpoints.google,
        requestBody: {
          'id_token': idToken,
          'role': 'passenger',
          'name': ?name,
          'phone': ?phone,
        },
      );
      final profileRequest = GoogleProfileRequest.fromResponse(response);
      if (profileRequest != null) {
        return Ok(
          GoogleProfileNeeded(
            email: profileRequest.email,
            name: profileRequest.name,
          ),
        );
      }
      final credentials = _credentialsFrom(response, fallbackEmail: '');
      await _secureSessionService.configurePersistence(rememberMe: true);
      await _persistSession(credentials);
      return Ok(GoogleSignedIn(credentials));
    } catch (error) {
      final message = switch (error) {
        ServerException(statusCode: 401) => _googleFailed,
        ServerException(statusCode: 403) => _accountSuspended,
        ServerException(statusCode: 409) =>
          completingProfile ? _phoneRegistered : _driverAccount,
        ServerException(statusCode: 400 || 422) => _signUpInvalid,
        ServerException(statusCode: 503) => _googleUnavailable,
        _ => null,
      };
      if (message != null) return Err(BusinessRuleFailure(message));
      return Err(
        FailureMapper.fromException(error, serverMessage: _signInFailed),
      );
    }
  }

  @override
  Future<Result<SignUpResult, Failure>> registerPassenger({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final response = await _remoteDataSource.postData(
        AccountAuthEndpoints.register,
        requestBody: {
          'name': name,
          'email': email,
          'phone': phone,
          'password': password,
          'role': 'passenger',
        },
      );
      await _secureSessionService.configurePersistence(rememberMe: true);
      if (_needsVerification(response)) {
        return Ok(
          SignUpVerificationRequired(
            email: _responseEmail(response, fallback: email),
          ),
        );
      }
      final credentials = _credentialsFrom(response, fallbackEmail: email);
      await _persistSession(credentials);
      return Ok(SignUpAuthenticated(credentials));
    } catch (error) {
      if (error case ServerException(statusCode: 409)) {
        return const Err(EmailAlreadyRegisteredFailure());
      }
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: _signUpFailed,
          validationMessage: _signUpInvalid,
        ),
      );
    }
  }

  @override
  Future<Result<AuthCredentials, Failure>> verifyOtp({
    required String email,
    required String code,
  }) async {
    try {
      final response = await _remoteDataSource.postData(
        AccountAuthEndpoints.verifyOtp,
        requestBody: {'email': email, 'code': code},
      );
      final credentials = _credentialsFrom(response, fallbackEmail: email);
      await _persistSession(credentials);
      return Ok(credentials);
    } catch (error) {
      final failure = FailureMapper.fromException(
        error,
        serverMessage: _verifyFailed,
      );
      return Err(
        failure is ValidationFailure
            ? const InvalidVerificationCodeFailure()
            : failure,
      );
    }
  }

  @override
  Future<Result<void, Failure>> requestVerificationCode({
    required String email,
  }) => _postExpectingSuccess(AccountAuthEndpoints.requestOtp, {
    'email': email,
  }, failureMessage: _resendFailed);

  @override
  Future<Result<void, Failure>> resetPassword({required String email}) =>
      _postExpectingSuccess(
        AccountAuthEndpoints.forgotPassword,
        {'email': email},
        failureMessage: _resetRequestFailed,
        invalidRequest: const InvalidEmailFailure(),
      );

  @override
  Future<Result<void, Failure>> verifyResetOtp({
    required String email,
    required String code,
  }) => _postExpectingSuccess(
    AccountAuthEndpoints.verifyResetOtp,
    {'email': email, 'code': code},
    failureMessage: _verifyFailed,
    rejected: const InvalidVerificationCodeFailure(),
    invalidRequest: const InvalidVerificationCodeFailure(),
  );

  @override
  Future<Result<void, Failure>> confirmResetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => _postExpectingSuccess(
    AccountAuthEndpoints.resetPassword,
    {'email': email, 'code': code, 'newPassword': newPassword},
    failureMessage: _resetFailed,
    invalidRequest: const InvalidVerificationCodeFailure(_expiredResetCode),
  );

  Future<Result<void, Failure>> _postExpectingSuccess(
    String endpoint,
    Map<String, dynamic> requestBody, {
    required String failureMessage,
    Failure? rejected,
    Failure? invalidRequest,
  }) async {
    try {
      final response = await _remoteDataSource.postJson(
        endpoint,
        requestBody: requestBody,
      );
      if (response['success'] == true) return const Ok(null);
      return Err(rejected ?? ServerFailure(failureMessage));
    } catch (error) {
      final failure = FailureMapper.fromException(
        error,
        serverMessage: failureMessage,
        validationMessage: failureMessage,
      );
      if (failure is ValidationFailure && invalidRequest != null) {
        return Err(invalidRequest);
      }
      return Err(failure);
    }
  }

  AuthCredentials _credentialsFrom(
    Map<String, dynamic> response, {
    required String fallbackEmail,
  }) {
    final token = _text(response['token']);
    final refreshToken = _text(response['refreshToken']);
    final user = response['user'];
    if (token.isEmpty || refreshToken.isEmpty || user is! Map) {
      throw const DataParsingException(
        message: 'Authentication response did not contain a valid session.',
      );
    }
    final passengerId = _text(user['id']);
    if (passengerId.isEmpty) {
      throw const DataParsingException(
        message: 'Authentication response did not contain a passenger ID.',
      );
    }
    final email = _text(user['email']);
    return AuthCredentials(
      passengerId: passengerId,
      passengerName: _text(
        user['name'] ?? user['full_name'] ?? user['fullName'],
      ),
      passengerEmail: email.isEmpty ? fallbackEmail : email,
      passengerPhone: _text(user['phone']),
      token: token,
      refreshToken: refreshToken,
      needsVerification: _needsVerification(response),
    );
  }

  Future<void> _persistSession(AuthCredentials credentials) async {
    final passengerId = credentials.passengerId;
    await _secureSessionService.saveToken(credentials.token);
    await _secureSessionService.saveRefreshToken(credentials.refreshToken);
    await _secureSessionService.savePassengerId(passengerId);
    final cached = await _secureSessionService.readProfile(passengerId);
    await _secureSessionService.saveProfile(passengerId, {
      for (final MapEntry(:key, :value) in cached.entries)
        if (value is String) key: value,
      'name': _displayName(
        incoming: credentials.passengerName.trim(),
        cached: SafeParse.toStringValue(cached['name']),
      ),
      'email': credentials.passengerEmail,
      'phone': credentials.passengerPhone,
    });
    await Future.wait(StorageKeys.legacyProfileKeys.map(_preferences.remove));
  }

  String _displayName({required String incoming, required String cached}) {
    bool isRealName(String name) => name.isNotEmpty && !name.contains('@');
    return isRealName(incoming) || !isRealName(cached) ? incoming : cached;
  }

  bool _needsVerification(Map<String, dynamic> response) =>
      response['needsVerification'] == true;

  String _responseEmail(
    Map<String, dynamic> response, {
    required String fallback,
  }) {
    final email = _text(response['email']).trim();
    return email.isEmpty ? fallback : email;
  }

  String _text(Object? value) => value?.toString() ?? '';
}
