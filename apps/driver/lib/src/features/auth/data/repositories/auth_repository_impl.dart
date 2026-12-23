import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/session/storage_keys.dart';
import 'package:driver/src/features/auth/data/datasources/auth_endpoints.dart';
import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:driver/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:driver/src/features/auth/domain/entities/sign_up_result.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:foundation/foundation.dart';

const _signInFailed = 'Could not sign in. Try again.';
const _signInInvalid = 'Check your email and password and try again.';
const _signUpFailed = 'Could not create your account. Try again.';
const _signUpInvalid = 'Check your details and try again.';
const _alreadyRegistered = 'This email or phone number is already registered.';
const _googleFailed = 'Google sign-in failed. Try again.';
const _googleUnavailable = 'Google sign-in is unavailable right now.';
const _passengerAccount =
    'This email belongs to a passenger account. Use the passenger app.';
const _phoneRegistered = 'This phone number is already registered.';
const _accountSuspended = 'This account is suspended.';
const _resetRequestFailed =
    'Could not send the verification code. Check your email and try again.';
const _verifyFailed = 'Could not verify your code. Try again.';
const _invalidSignUpCode =
    'That code is invalid or expired. Request a new code and try again.';
const _resendFailed = 'Could not send a new code. Try again.';
const _resetFailed = 'Could not reset your password. Try again.';
const _expiredResetCode =
    'That verification code is invalid or expired. Request a new code and try again.';

final class AuthRepositoryImpl({
  required this._remoteDataSource,
  required this._secureSessionService,
  this._onSessionStarted,
}) implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final SessionStore _secureSessionService;
  final void Function()? _onSessionStarted;

  @override
  Future<Result<AuthCredentials, Failure>> authenticate({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    try {
      final response = await _remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: {'email': email, 'password': password, 'role': 'driver'},
      );
      return Ok(await _startSession(response, remember: rememberMe));
    } catch (error) {
      if (error case ServerException(statusCode: 401)) {
        return const Err(InvalidCredentialsFailure());
      }
      if (error case ServerException(statusCode: 403)) {
        return const Err(BusinessRuleFailure(_accountSuspended));
      }
      final failure = FailureMapper.fromException(
        error,
        serverMessage: _signInFailed,
      );
      return Err(
        failure is ValidationFailure
            ? const BusinessRuleFailure(_signInInvalid)
            : failure,
      );
    }
  }

  @override
  Future<Result<GoogleSignInOutcome, Failure>> signInWithGoogle({
    required String idToken,
    String? name,
    String? phone,
    String? vehicleType,
    String? plateNumber,
  }) async {
    final completingProfile = phone != null;
    try {
      final response = await _remoteDataSource.postData(
        AuthEndpoints.google,
        requestBody: {
          'id_token': idToken,
          'role': 'driver',
          'name': ?name,
          'phone': ?phone,
          'vehicle_type': ?vehicleType,
          'plate_number': ?plateNumber,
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
      return Ok(GoogleSignedIn(await _startSession(response, remember: true)));
    } catch (error) {
      final message = switch (error) {
        ServerException(statusCode: 401) => _googleFailed,
        ServerException(statusCode: 403) => _accountSuspended,
        ServerException(statusCode: 409) =>
          completingProfile ? _phoneRegistered : _passengerAccount,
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
  Future<Result<SignUpResult, Failure>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String vehicleType,
    required String plateNumber,
  }) async {
    try {
      final response = await _remoteDataSource.postData(
        AccountAuthEndpoints.register,
        requestBody: {
          'role': 'driver',
          'name': name,
          'email': email,
          'phone': phone,
          'password': password,
          'vehicle_type': vehicleType,
          'plate_number': plateNumber,
        },
      );
      if (_needsVerification(response)) {
        return Ok(
          SignUpVerificationRequired(
            email: _responseEmail(response, fallback: email),
          ),
        );
      }
      return Ok(
        SignUpAuthenticated(await _startSession(response, remember: true)),
      );
    } catch (error) {
      if (error case ServerException(statusCode: 409)) {
        return const Err(BusinessRuleFailure(_alreadyRegistered));
      }
      final failure = FailureMapper.fromException(
        error,
        serverMessage: _signUpFailed,
        validationMessage: _signUpInvalid,
      );
      return Err(
        failure is ValidationFailure
            ? BusinessRuleFailure(failure.message)
            : failure,
      );
    }
  }

  @override
  Future<Result<AuthCredentials, Failure>> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    try {
      final response = await _remoteDataSource.postData(
        AccountAuthEndpoints.verifyOtp,
        requestBody: {'email': email, 'code': code},
      );
      return Ok(await _startSession(response, remember: true));
    } catch (error) {
      if (error case ServerException(statusCode: 409)) {
        return const Err(BusinessRuleFailure(_alreadyRegistered));
      }
      final failure = FailureMapper.fromException(
        error,
        serverMessage: _verifyFailed,
      );
      return Err(
        failure is ValidationFailure
            ? const InvalidVerificationCodeFailure(_invalidSignUpCode)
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
  Future<Result<void, Failure>> confirmPasswordReset({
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
      if (failure is ValidationFailure) {
        return Err(invalidRequest ?? BusinessRuleFailure(failureMessage));
      }
      return Err(failure);
    }
  }

  Future<AuthCredentials> _startSession(
    Map<String, dynamic> response, {
    required bool remember,
  }) async {
    final session = _sessionFrom(response);
    await _persistSession(session);
    await _secureSessionService.saveRememberSession(remember);
    _onSessionStarted?.call();
    return session.credentials;
  }

  _DriverSession _sessionFrom(Map<String, dynamic> response) {
    final body = switch (response['data']) {
      final Map<String, dynamic> data => data,
      _ => response,
    };
    final driverData = body['driver'] ?? body['user'];
    if (driverData is! Map) {
      throw const DataParsingException(
        message: 'Authentication response did not contain a driver.',
      );
    }
    final driver = Map<String, dynamic>.from(driverData);
    final token = _text(body['token']);
    final refreshToken = _text(body['refreshToken']);
    final driverId = _firstText(driver, ['userId', 'user_id', 'id']);
    if (token.isEmpty || refreshToken.isEmpty || driverId.isEmpty) {
      throw const DataParsingException(
        message: 'Authentication response did not contain a complete session.',
      );
    }
    return _DriverSession(
      token: token,
      refreshToken: refreshToken,
      phone: _firstText(driver, ['phone', 'phoneNumber', 'phone_number']),
      credentials: AuthCredentials(
        driverId: driverId,
        driverName: _text(driver['name']),
        driverEmail: _text(driver['email']),
        vehicleType: _firstText(driver, ['vehicleType', 'vehicle_type']),
        plateNumber: _firstText(driver, ['plateNumber', 'plate_number']),
        rating: SafeParse.toDouble(driver['rating']),
      ),
    );
  }

  Future<void> _persistSession(_DriverSession session) async {
    final credentials = session.credentials;
    final rating = credentials.rating;
    await _secureSessionService.saveToken(session.token);
    await _secureSessionService.saveRefreshToken(session.refreshToken);
    await _secureSessionService.saveDriverId(credentials.driverId);
    await _secureSessionService.saveProfile(credentials.driverId, {
      StorageKeys.driverName: credentials.driverName,
      StorageKeys.driverPhone: session.phone,
      StorageKeys.driverEmail: credentials.driverEmail,
      StorageKeys.vehicleType: credentials.vehicleType,
      StorageKeys.plateNumber: credentials.plateNumber,
      StorageKeys.rating: rating > 0 ? rating.toStringAsFixed(1) : '—',
    });
  }

  Map<String, dynamic> _body(Map<String, dynamic> response) =>
      switch (response['data']) {
        final Map<String, dynamic> data => data,
        _ => response,
      };

  bool _needsVerification(Map<String, dynamic> response) =>
      _body(response)['needsVerification'] == true;

  String _responseEmail(
    Map<String, dynamic> response, {
    required String fallback,
  }) {
    final email = _text(_body(response)['email']).trim();
    return email.isEmpty ? fallback : email;
  }

  String _text(Object? value) => value?.toString() ?? '';

  String _firstText(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = _text(source[key]);
      if (value.isNotEmpty) return value;
    }
    return '';
  }
}

final class const _DriverSession({
  required final String token,
  required final String refreshToken,
  required final String phone,
  required final AuthCredentials credentials,
});
