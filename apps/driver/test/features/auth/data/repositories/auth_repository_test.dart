import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/session/storage_keys.dart';
import 'package:driver/src/features/auth/data/datasources/auth_endpoints.dart';
import 'package:driver/src/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:driver/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:driver/src/features/auth/domain/entities/sign_up_result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class MockSecureSessionService extends Mock implements SessionStore {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthRemoteDataSource remoteDataSource;
  late MockSecureSessionService secureSessionService;
  late AuthRepositoryImpl repository;

  setUp(() async {
    remoteDataSource = MockAuthRemoteDataSource();
    secureSessionService = MockSecureSessionService();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    repository = AuthRepositoryImpl(
      remoteDataSource: remoteDataSource,
      secureSessionService: secureSessionService,
    );

    when(() => secureSessionService.saveToken(any())).thenAnswer((_) async {});
    when(() => secureSessionService.saveRefreshToken(any()))
        .thenAnswer((_) async {});
    when(() => secureSessionService.saveDriverId(any()))
        .thenAnswer((_) async {});
    when(() => secureSessionService.saveProfile(any(), any()))
        .thenAnswer((_) async {});
    when(() => secureSessionService.saveRememberSession(any()))
        .thenAnswer((_) async {});
  });

  test('normalizes numeric driver IDs before persisting the session', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: {
          'email': 'driver@example.com',
          'password': 'secret-password',
          'role': 'driver',
        },
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'token': 'jwt-token',
        'refreshToken': 'refresh-jwt-token',
        'user': <String, dynamic>{
          'id': 42,
          'name': 'Test Driver',
          'email': 'driver@example.com',
          'vehicleType': 'sedan',
          'plateNumber': 'ABC-123',
          'rating': 4.75,
        },
      },
    );

    final result = await repository.authenticate(
      email: 'driver@example.com',
      password: 'secret-password',
    );

    late AuthCredentials credentials;
    result.fold(
      (failure) => fail('Expected credentials, got ${failure.message}'),
      (value) => credentials = value,
    );
    expect(credentials.driverId, '42');
    expect(credentials.driverName, 'Test Driver');
    expect(credentials.rating, 4.75);
    expect(credentials.toJson().keys, isNot(contains('token')));
    expect(credentials.toJson().keys, isNot(contains('refreshToken')));
    expect(credentials.toString(), isNot(contains('jwt-token')));
    expect(credentials.toJson().values, isNot(contains('jwt-token')));
    verify(() => secureSessionService.saveToken('jwt-token')).called(1);
    verify(() => secureSessionService.saveRefreshToken('refresh-jwt-token'))
        .called(1);
    verify(() => secureSessionService.saveDriverId('42')).called(1);
  });

  test('remembers the session only when asked', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'token': 'jwt-token',
        'refreshToken': 'refresh-jwt-token',
        'user': <String, dynamic>{'id': 42, 'name': 'Test Driver'},
      },
    );

    await repository.authenticate(
      email: 'driver@example.com',
      password: 'secret-password',
    );
    verify(() => secureSessionService.saveRememberSession(false)).called(1);

    await repository.authenticate(
      email: 'driver@example.com',
      password: 'secret-password',
      rememberMe: true,
    );
    verify(() => secureSessionService.saveRememberSession(true)).called(1);
  });

  test('restarts session handling once a new session is stored', () async {
    var sessionStarts = 0;
    final repositoryWithHook = AuthRepositoryImpl(
      remoteDataSource: remoteDataSource,
      secureSessionService: secureSessionService,
      onSessionStarted: () => sessionStarts++,
    );
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'token': 'jwt-token',
        'refreshToken': 'refresh-jwt-token',
        'user': <String, dynamic>{'id': 'driver-1', 'name': 'Test Driver'},
      },
    );

    final result = await repositoryWithHook.authenticate(
      email: 'driver@example.com',
      password: 'secret-password',
    );

    expect(result, isA<Ok<AuthCredentials, Failure>>());
    expect(sessionStarts, 1);
  });

  test(
    'uses the authenticated user ID from a profile-shaped response',
    () async {
      when(
        () => remoteDataSource.postData(
          AccountAuthEndpoints.login,
          requestBody: {
            'email': 'driver@example.com',
            'password': 'secret-password',
            'role': 'driver',
          },
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'token': 'jwt-token',
          'refreshToken': 'refresh-jwt-token',
          'driver': <String, dynamic>{
            'id': 7,
            'userId': 42,
            'name': 'Test Driver',
            'email': 'driver@example.com',
          },
        },
      );

      final result = await repository.authenticate(
        email: 'driver@example.com',
        password: 'secret-password',
      );

      expect(result.isOk, isTrue);
      verify(() => secureSessionService.saveDriverId('42')).called(1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
      final saved =
          verify(() => secureSessionService.saveProfile('42', captureAny()))
                  .captured
                  .single
              as Map;
      expect(saved['vehicle_type'], isEmpty);
      expect(saved['plate_number'], isEmpty);
    },
  );

  test('returns a server failure for malformed session data', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'token': 'jwt-token',
        'user': <String, dynamic>{},
      },
    );

    final result = await repository.authenticate(
      email: 'driver@example.com',
      password: 'secret-password',
    );

    expect(result.isErr, isTrue);
    verifyNever(() => secureSessionService.saveToken(any()));
    verifyNever(() => secureSessionService.saveRefreshToken(any()));
    verifyNever(() => secureSessionService.saveDriverId(any()));
  });

  test(
    'rejects a session without a refresh token before persistence',
    () async {
      when(
        () => remoteDataSource.postData(
          AccountAuthEndpoints.login,
          requestBody: any(named: 'requestBody'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'token': 'jwt-token',
          'user': <String, dynamic>{
            'id': 42,
            'name': 'Test Driver',
            'email': 'driver@example.com',
          },
        },
      );

      final result = await repository.authenticate(
        email: 'driver@example.com',
        password: 'secret-password',
      );

      expect(result.isErr, isTrue);
      verifyNever(() => secureSessionService.saveToken(any()));
      verifyNever(() => secureSessionService.saveRefreshToken(any()));
      verifyNever(() => secureSessionService.saveDriverId(any()));
    },
  );

  test(
    'resetPassword succeeds only when response Body indicates success',
    () async {
      when(
        () => remoteDataSource.postJson(
          AccountAuthEndpoints.forgotPassword,
          requestBody: {'email': 'driver@example.com'},
        ),
      ).thenAnswer((_) async => <String, dynamic>{'success': true});

      final okResult = await repository.resetPassword(
        email: 'driver@example.com',
      );
      expect(okResult.isOk, isTrue);

      when(
        () => remoteDataSource.postJson(
          AccountAuthEndpoints.forgotPassword,
          requestBody: {'email': 'driver@example.com'},
        ),
      ).thenAnswer((_) async => <String, dynamic>{'success': false});

      final errResult = await repository.resetPassword(
        email: 'driver@example.com',
      );
      expect(errResult.isErr, isTrue);
    },
  );

  group('password recovery validation failures', () {
    test('maps HTTP 400 on resetPassword to InvalidEmailFailure with clear message', () async {
      when(
        () => remoteDataSource.postJson(
          AccountAuthEndpoints.forgotPassword,
          requestBody: {'email': 'bad@email'},
        ),
      ).thenThrow(
        const ServerException(
          message: 'Enter a valid email address.',
          statusCode: 400,
        ),
      );

      final result = await repository.resetPassword(email: 'bad@email');
      result.fold((failure) {
        expect(failure, isA<InvalidEmailFailure>());
        expect(
          ErrorHandler.getErrorMessage(failure),
          'Enter a valid email address.',
        );
      }, (_) => fail('Expected failure'));
    });

    test(
      'maps HTTP 400 on verifyResetOtp to InvalidVerificationCodeFailure',
      () async {
        when(
          () => remoteDataSource.postJson(
            AccountAuthEndpoints.verifyResetOtp,
            requestBody: {'email': 'driver@example.com', 'code': '000000'},
          ),
        ).thenThrow(
          const ServerException(
            message: 'invalid or expired otp',
            statusCode: 400,
          ),
        );

        final result = await repository.verifyResetOtp(
          email: 'driver@example.com',
          code: '000000',
        );
        result.fold((failure) {
          expect(failure, isA<InvalidVerificationCodeFailure>());
          expect(
            ErrorHandler.getErrorMessage(failure),
            'That verification code is invalid or expired. Try again.',
          );
        }, (_) => fail('Expected failure'));
      },
    );

    test(
      'maps HTTP 400 on confirmPasswordReset to InvalidVerificationCodeFailure',
      () async {
        when(
          () => remoteDataSource.postJson(
            AccountAuthEndpoints.resetPassword,
            requestBody: {
              'email': 'driver@example.com',
              'code': '000000',
              'newPassword': 'new-password',
            },
          ),
        ).thenThrow(
          const ServerException(
            message: 'invalid or expired otp',
            statusCode: 400,
          ),
        );

        final result = await repository.confirmPasswordReset(
          email: 'driver@example.com',
          code: '000000',
          newPassword: 'new-password',
        );
        result.fold((failure) {
          expect(failure, isA<InvalidVerificationCodeFailure>());
          expect(
            ErrorHandler.getErrorMessage(failure),
            'That verification code is invalid or expired. Request a new code and try again.',
          );
        }, (_) => fail('Expected failure'));
      },
    );
  });

  test('registers a driver and persists the returned session', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.register,
        requestBody: {
          'role': 'driver',
          'name': 'New Driver',
          'email': 'new@example.com',
          'phone': '+639171234567',
          'password': 'secret-password',
          'vehicle_type': 'Sedan',
          'plate_number': 'ABC 1234',
        },
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'success': true,
        'data': <String, dynamic>{
          'token': 'jwt-token',
          'refreshToken': 'refresh-jwt-token',
          'user': <String, dynamic>{'id': 7, 'name': 'New Driver'},
        },
      },
    );

    final result = await repository.register(
      name: 'New Driver',
      email: 'new@example.com',
      phone: '+639171234567',
      password: 'secret-password',
      vehicleType: 'Sedan',
      plateNumber: 'ABC 1234',
    );

    expect(result.isOk, isTrue);
    result.fold(
      (failure) => fail('Expected a session, got $failure'),
      (signUp) => expect(signUp, isA<SignUpAuthenticated>()),
    );
    verify(() => secureSessionService.saveDriverId('7')).called(1);
    verify(() => secureSessionService.saveRefreshToken('refresh-jwt-token'))
        .called(1);
  });

  test('holds a new driver until the emailed code is confirmed', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.register,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'success': true,
        'data': <String, dynamic>{
          'email': 'new@example.com',
          'needsVerification': true,
        },
      },
    );

    final result = await repository.register(
      name: 'New Driver',
      email: 'New@Example.com',
      phone: '+639171234567',
      password: 'secret-password',
      vehicleType: 'Sedan',
      plateNumber: 'ABC 1234',
    );

    result.fold(
      (failure) => fail('Expected verification, got $failure'),
      (signUp) => expect(
        signUp,
        const SignUpVerificationRequired(email: 'new@example.com'),
      ),
    );
    verifyNever(() => secureSessionService.saveToken(any()));
  });

  test(
    'starts the driver session once the emailed code is confirmed',
    () async {
      when(
        () => remoteDataSource.postData(
          AccountAuthEndpoints.verifyOtp,
          requestBody: {'email': 'new@example.com', 'code': '123456'},
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'token': 'jwt-token',
            'refreshToken': 'refresh-jwt-token',
            'user': <String, dynamic>{
              'id': 9,
              'name': 'New Driver',
              'email': 'new@example.com',
              'vehicleType': 'Sedan',
              'plateNumber': 'ABC 1234',
            },
          },
        },
      );

      final result = await repository.verifyEmailCode(
        email: 'new@example.com',
        code: '123456',
      );

      expect(result.isOk, isTrue);
      verify(() => secureSessionService.saveDriverId('9')).called(1);
      verify(() => secureSessionService.saveToken('jwt-token')).called(1);
    },
  );

  test('treats a rejected sign-up code as an invalid code', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.verifyOtp,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenThrow(const ServerException(message: 'invalid', statusCode: 400));

    final result = await repository.verifyEmailCode(
      email: 'new@example.com',
      code: '000000',
    );

    result.fold(
      (failure) => expect(failure, isA<InvalidVerificationCodeFailure>()),
      (_) => fail('Expected an invalid code failure'),
    );
    verifyNever(() => secureSessionService.saveToken(any()));
  });

  test('maps a registration conflict to a clear message', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.register,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenThrow(const ServerException(message: 'conflict', statusCode: 409));

    final result = await repository.register(
      name: 'New Driver',
      email: 'taken@example.com',
      phone: '+639171234567',
      password: 'secret-password',
      vehicleType: 'Sedan',
      plateNumber: 'ABC 1234',
    );

    result.fold(
      (failure) => expect(
        ErrorHandler.getErrorMessage(failure),
        'This email or phone number is already registered.',
      ),
      (_) => fail('Expected a conflict failure'),
    );
    verifyNever(() => secureSessionService.saveToken(any()));
  });

  test('says the email is taken when a confirmed sign-up conflicts', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.verifyOtp,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenThrow(const ServerException(message: 'conflict', statusCode: 409));

    final result = await repository.verifyEmailCode(
      email: 'taken@example.com',
      code: '123456',
    );

    result.fold(
      (failure) => expect(
        ErrorHandler.getErrorMessage(failure),
        'This email or phone number is already registered.',
      ),
      (_) => fail('Expected a conflict failure'),
    );
    verifyNever(() => secureSessionService.saveToken(any()));
  });

  test('shows a clear message when sign-in details are rejected', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenThrow(const ServerException(message: 'bad request', statusCode: 400));

    final result = await repository.authenticate(
      email: 'driver@example.com',
      password: 'secret-password',
    );

    result.fold(
      (failure) => expect(
        ErrorHandler.getErrorMessage(failure),
        'Check your email and password and try again.',
      ),
      (_) => fail('Expected a sign-in failure'),
    );
  });

  test('shows a clear message when a new code cannot be sent', () async {
    when(
      () => remoteDataSource.postJson(
        AccountAuthEndpoints.requestOtp,
        requestBody: {'email': 'driver@example.com'},
      ),
    ).thenThrow(const ServerException(message: 'bad request', statusCode: 422));

    final result = await repository.requestVerificationCode(
      email: 'driver@example.com',
    );

    result.fold(
      (failure) => expect(
        ErrorHandler.getErrorMessage(failure),
        'Could not send a new code. Try again.',
      ),
      (_) => fail('Expected a resend failure'),
    );
  });

  test('tells a suspended account why it cannot sign in', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenThrow(const ServerException(message: 'forbidden', statusCode: 403));

    final result = await repository.authenticate(
      email: 'driver@example.com',
      password: 'correct-password',
    );

    expect(
      result,
      const Err<AuthCredentials, Failure>(
        BusinessRuleFailure('This account is suspended.'),
      ),
    );
  });

  test('maps a rejected sign-in to InvalidCredentialsFailure', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenThrow(
      const ServerException(message: 'unauthorized', statusCode: 401),
    );

    final result = await repository.authenticate(
      email: 'driver@example.com',
      password: 'wrong-password',
    );

    expect(
      result,
      const Err<AuthCredentials, Failure>(InvalidCredentialsFailure()),
    );
  });

  test('reads a session whose data field is not an object', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'data': 'unexpected',
        'token': 'jwt-token',
        'refreshToken': 'refresh-jwt-token',
        'user': <String, dynamic>{'id': 42, 'name': 'Test Driver'},
      },
    );

    final result = await repository.authenticate(
      email: 'driver@example.com',
      password: 'secret-password',
    );

    expect(result.isOk, isTrue);
    verify(() => secureSessionService.saveDriverId('42')).called(1);
  });

  test('parses a rating sent as text', () async {
    when(
      () => remoteDataSource.postData(
        AccountAuthEndpoints.login,
        requestBody: any(named: 'requestBody'),
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'token': 'jwt-token',
        'refreshToken': 'refresh-jwt-token',
        'user': <String, dynamic>{'id': 42, 'rating': '4.5'},
      },
    );

    final result = await repository.authenticate(
      email: 'driver@example.com',
      password: 'secret-password',
    );

    result.fold(
      (failure) => fail('Expected credentials, got ${failure.message}'),
      (credentials) => expect(credentials.rating, 4.5),
    );
    final saved =
        verify(() => secureSessionService.saveProfile('42', captureAny()))
                .captured
                .single
            as Map<String, String>;
    expect(saved[StorageKeys.rating], '4.5');
  });

  test('treats a declined reset code check as an invalid code', () async {
    when(
      () => remoteDataSource.postJson(
        AccountAuthEndpoints.verifyResetOtp,
        requestBody: {'email': 'driver@example.com', 'code': '123456'},
      ),
    ).thenAnswer((_) async => <String, dynamic>{'success': false});

    final result = await repository.verifyResetOtp(
      email: 'driver@example.com',
      code: '123456',
    );

    expect(result, const Err<void, Failure>(InvalidVerificationCodeFailure()));
  });

  group('Google sign-in', () {
    test('asks for a profile when the account is new', () async {
      when(
        () => remoteDataSource.postData(
          AuthEndpoints.google,
          requestBody: {'id_token': 'id-token', 'role': 'driver'},
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'needsProfile': true,
          'email': 'new@example.com',
          'name': 'New Driver',
        },
      );

      final result = await repository.signInWithGoogle(idToken: 'id-token');

      expect(
        result,
        const Ok<GoogleSignInOutcome, Failure>(
          GoogleProfileNeeded(email: 'new@example.com', name: 'New Driver'),
        ),
      );
      verifyNever(() => secureSessionService.saveToken(any()));
    });

    test('sends the profile and starts a remembered session', () async {
      when(
        () => remoteDataSource.postData(
          AuthEndpoints.google,
          requestBody: {
            'id_token': 'id-token',
            'role': 'driver',
            'name': 'New Driver',
            'phone': '+639171234567',
            'vehicle_type': 'Bao Bao',
            'plate_number': 'ABC 1234',
          },
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'token': 'jwt-token',
          'refreshToken': 'refresh-jwt-token',
          'user': <String, dynamic>{'id': 9, 'name': 'New Driver'},
        },
      );

      final result = await repository.signInWithGoogle(
        idToken: 'id-token',
        name: 'New Driver',
        phone: '+639171234567',
        vehicleType: 'Bao Bao',
        plateNumber: 'ABC 1234',
      );

      expect(result.isOk, isTrue);
      verify(() => secureSessionService.saveToken('jwt-token')).called(1);
      verify(() => secureSessionService.saveRememberSession(true)).called(1);
    });

    test('names the other app when the email is a passenger account', () async {
      when(
        () => remoteDataSource.postData(
          AuthEndpoints.google,
          requestBody: any(named: 'requestBody'),
        ),
      ).thenThrow(const ServerException(statusCode: 409, message: 'conflict'));

      final first = await repository.signInWithGoogle(idToken: 'id-token');
      final completing = await repository.signInWithGoogle(
        idToken: 'id-token',
        phone: '+639171234567',
      );

      expect(
        first,
        const Err<GoogleSignInOutcome, Failure>(
          BusinessRuleFailure(
            'This email belongs to a passenger account. Use the passenger app.',
          ),
        ),
      );
      expect(
        completing,
        const Err<GoogleSignInOutcome, Failure>(
          BusinessRuleFailure('This phone number is already registered.'),
        ),
      );
    });
  });
}
