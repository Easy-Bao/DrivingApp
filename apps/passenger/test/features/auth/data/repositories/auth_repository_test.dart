import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/auth/data/datasources/auth_endpoints.dart';
import 'package:passenger/src/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:passenger/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:passenger/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:passenger/src/features/auth/domain/entities/sign_up_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class MockSecureSessionService extends Mock implements SessionStore {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthRemoteDataSource remoteDataSource;
  late MockSecureSessionService secureSessionService;
  late SharedPreferences preferences;
  late AuthRepositoryImpl repository;

  setUp(() async {
    remoteDataSource = MockAuthRemoteDataSource();
    secureSessionService = MockSecureSessionService();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = await SharedPreferences.getInstance();
    repository = AuthRepositoryImpl(
      remoteDataSource: remoteDataSource,
      secureSessionService: secureSessionService,
      preferences: preferences,
    );

    when(() => secureSessionService.saveToken(any())).thenAnswer((_) async {});
    when(
      () => secureSessionService.configurePersistence(
        rememberMe: any(named: 'rememberMe'),
      ),
    ).thenAnswer((_) async {});
    when(() => secureSessionService.saveRefreshToken(any()))
        .thenAnswer((_) async {});
    when(() => secureSessionService.savePassengerId(any()))
        .thenAnswer((_) async {});
    when(() => secureSessionService.clearAll()).thenAnswer((_) async {});
    when(() => secureSessionService.readProfile(any()))
        .thenAnswer((_) async => {});
    when(() => secureSessionService.saveProfile(any(), any()))
        .thenAnswer((_) async {});
  });

  group('AuthRepository.authenticate', () {
    test(
      'keeps an unchecked sign-in choice through OTP verification',
      () async {
        when(
          () => remoteDataSource.postData(
            any(),
            requestBody: any(named: 'requestBody'),
          ),
        ).thenAnswer(
          (_) async => {
            'token': 'access',
            'refreshToken': 'refresh',
            'user': {
              'id': 42,
              'name': 'Passenger',
              'email': 'passenger@example.com',
            },
            'needsVerification': true,
          },
        );
        expect(
          (await repository.authenticate(
            email: 'passenger@example.com',
            password: 'password',
            rememberMe: false,
          )).isOk,
          isTrue,
        );
        expect(
          (await repository.verifyOtp(
            email: 'passenger@example.com',
            code: '123456',
          )).isOk,
          isTrue,
        );
        verify(
          () => secureSessionService.configurePersistence(rememberMe: false),
        ).called(1);
        verifyNever(
          () => secureSessionService.configurePersistence(rememberMe: true),
        );
      },
    );

    test(
      'maps the server session and persists sensitive identity securely',
      () async {
        when(
          () => remoteDataSource.postData(
            AccountAuthEndpoints.login,
            requestBody: {
              'email': 'passenger@example.com',
              'password': 'secret-password',
              'role': 'passenger',
            },
          ),
        ).thenAnswer(
          (_) async => <String, dynamic>{
            'token': 'jwt-token',
            'refreshToken': 'refresh-jwt-token',
            'user': <String, dynamic>{
              'id': 42,
              'name': 'Test Passenger',
              'email': 'passenger@example.com',
              'phone': '+639170000001',
            },
          },
        );

        final result = await repository.authenticate(
          email: 'passenger@example.com',
          password: 'secret-password',
        );

        late AuthCredentials credentials;
        result.fold(
          (failure) => fail('Expected credentials, got ${failure.message}'),
          (value) => credentials = value,
        );
        expect(
          credentials,
          const AuthCredentials(
            passengerId: '42',
            passengerName: 'Test Passenger',
            passengerEmail: 'passenger@example.com',
            passengerPhone: '+639170000001',
            token: 'jwt-token',
            refreshToken: 'refresh-jwt-token',
          ),
        );
        verify(() => secureSessionService.saveToken('jwt-token')).called(1);
        verify(() => secureSessionService.saveRefreshToken('refresh-jwt-token'))
            .called(1);
        verify(() => secureSessionService.savePassengerId('42')).called(1);

        expect(preferences.containsKey('jwt_token'), isFalse);
        expect(preferences.containsKey('passenger_id'), isFalse);
        expect(preferences.getKeys(), isEmpty);
      },
    );

    test(
      'stores nothing from a sign-in that still needs verification',
      () async {
        when(
          () => remoteDataSource.postData(
            AccountAuthEndpoints.login,
            requestBody: any(named: 'requestBody'),
          ),
        ).thenAnswer(
          (_) async => <String, dynamic>{
            'token': 'jwt-token',
            'refreshToken': 'refresh-jwt-token',
            'user': <String, dynamic>{'id': 42, 'name': 'Test Passenger'},
            'needsVerification': true,
          },
        );

        final result = await repository.authenticate(
          email: 'passenger@example.com',
          password: 'secret-password',
          rememberMe: true,
        );

        result.fold(
          (failure) => fail('Expected credentials, got ${failure.message}'),
          (credentials) {
            expect(credentials.needsVerification, isTrue);
            expect(credentials.token, isEmpty);
            expect(credentials.passengerEmail, 'passenger@example.com');
          },
        );
        verify(() => secureSessionService.clearAll()).called(1);
        verifyNever(() => secureSessionService.saveToken(any()));
        verifyNever(() => secureSessionService.saveRefreshToken(any()));
        verifyNever(() => secureSessionService.savePassengerId(any()));
        expect(preferences.getKeys(), isEmpty);
      },
    );

    test('accepts a verification prompt that carries no session', () async {
      when(
        () => remoteDataSource.postData(
          AccountAuthEndpoints.login,
          requestBody: any(named: 'requestBody'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'email': 'passenger@example.com',
          'needsVerification': true,
        },
      );

      final result = await repository.authenticate(
        email: 'passenger@example.com',
        password: 'secret-password',
      );

      expect(result.isOk, isTrue);
      verifyNever(() => secureSessionService.saveToken(any()));
    });

    test(
      'returns a failure instead of empty credentials for malformed data',
      () async {
        when(
          () => remoteDataSource.postData(
            AccountAuthEndpoints.login,
            requestBody: any(named: 'requestBody'),
          ),
        ).thenAnswer(
          (_) async => <String, dynamic>{
            'token': '',
            'user': <String, dynamic>{},
            'needsVerification': false,
          },
        );

        final result = await repository.authenticate(
          email: 'passenger@example.com',
          password: 'secret-password',
        );

        expect(result.isErr, isTrue);
        verifyNever(() => secureSessionService.saveToken(any()));
        verifyNever(() => secureSessionService.savePassengerId(any()));
      },
    );

    test('returns a failure when the remote data source throws', () async {
      when(
        () => remoteDataSource.postData(
          AccountAuthEndpoints.login,
          requestBody: any(named: 'requestBody'),
        ),
      ).thenThrow(Exception('gateway unavailable'));

      final result = await repository.authenticate(
        email: 'passenger@example.com',
        password: 'secret-password',
      );

      expect(result.isErr, isTrue);
      verifyNever(() => secureSessionService.saveToken(any()));
      verifyNever(() => secureSessionService.savePassengerId(any()));
    });
  });

  test(
    'verifyOtp persists the session returned by the verification endpoint',
    () async {
      when(
        () => remoteDataSource.postData(
          AccountAuthEndpoints.verifyOtp,
          requestBody: {'email': 'passenger@example.com', 'code': '123456'},
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'token': 'verified-jwt',
          'refreshToken': 'verified-refresh-token',
          'user': <String, dynamic>{
            'id': 42,
            'name': 'Test Passenger',
            'email': 'passenger@example.com',
            'phone': '+639170000001',
          },
        },
      );

      final result = await repository.verifyOtp(
        email: 'passenger@example.com',
        code: '123456',
      );

      late AuthCredentials credentials;
      result.fold(
        (failure) => fail('Expected credentials, got ${failure.message}'),
        (value) => credentials = value,
      );
      expect(credentials.passengerId, '42');
      expect(credentials.token, 'verified-jwt');
      expect(credentials.refreshToken, 'verified-refresh-token');
      verify(() => secureSessionService.saveToken('verified-jwt')).called(1);
      verify(
        () => secureSessionService.saveRefreshToken('verified-refresh-token'),
      ).called(1);
      verify(() => secureSessionService.savePassengerId('42')).called(1);
      verifyNever(
        () => remoteDataSource.postData(
          AccountAuthEndpoints.login,
          requestBody: any(named: 'requestBody'),
        ),
      );
    },
  );

  test(
    'registerPassenger leaves pending verification outside the session',
    () async {
      when(
        () => remoteDataSource.postData(
          AccountAuthEndpoints.register,
          requestBody: {
            'name': 'Test Passenger',
            'email': 'passenger@example.com',
            'phone': '+639170000001',
            'password': 'secret-password',
            'role': 'passenger',
          },
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'email': 'passenger@example.com',
          'needsVerification': true,
        },
      );

      final result = await repository.registerPassenger(
        name: 'Test Passenger',
        email: 'passenger@example.com',
        phone: '+639170000001',
        password: 'secret-password',
      );

      expect(
        result,
        const Ok<SignUpResult, Failure>(
          SignUpVerificationRequired(email: 'passenger@example.com'),
        ),
      );
      verifyNever(() => secureSessionService.saveToken(any()));
      verifyNever(() => secureSessionService.saveRefreshToken(any()));
      verifyNever(() => secureSessionService.savePassengerId(any()));
    },
  );

  test(
    'verifyOtp rejects a completed session without a refresh token',
    () async {
      when(
        () => remoteDataSource.postData(
          AccountAuthEndpoints.verifyOtp,
          requestBody: {'email': 'passenger@example.com', 'code': '123456'},
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'token': 'verified-jwt',
          'user': <String, dynamic>{'id': 42},
        },
      );

      final result = await repository.verifyOtp(
        email: 'passenger@example.com',
        code: '123456',
      );

      expect(result.isErr, isTrue);
      verifyNever(() => secureSessionService.saveToken(any()));
      verifyNever(() => secureSessionService.saveRefreshToken(any()));
      verifyNever(() => secureSessionService.savePassengerId(any()));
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
            requestBody: {'email': 'passenger@example.com', 'code': '000000'},
          ),
        ).thenThrow(
          const ServerException(
            message: 'invalid or expired otp',
            statusCode: 400,
          ),
        );

        final result = await repository.verifyResetOtp(
          email: 'passenger@example.com',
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
      'maps HTTP 400 on confirmResetPassword to InvalidVerificationCodeFailure',
      () async {
        when(
          () => remoteDataSource.postJson(
            AccountAuthEndpoints.resetPassword,
            requestBody: {
              'email': 'passenger@example.com',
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

        final result = await repository.confirmResetPassword(
          email: 'passenger@example.com',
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

  group('error mapping', () {
    test('tells a suspended account why it cannot sign in', () async {
      when(
        () => remoteDataSource.postData(
          AccountAuthEndpoints.login,
          requestBody: any(named: 'requestBody'),
        ),
      ).thenThrow(const ServerException(message: 'forbidden', statusCode: 403));

      final result = await repository.authenticate(
        email: 'passenger@example.com',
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
          any(),
          requestBody: any(named: 'requestBody'),
        ),
      ).thenThrow(
        const ServerException(message: 'unauthorized', statusCode: 401),
      );

      final result = await repository.authenticate(
        email: 'passenger@example.com',
        password: 'wrong-password',
      );

      expect(
        result,
        const Err<AuthCredentials, Failure>(InvalidCredentialsFailure()),
      );
      verifyNever(() => secureSessionService.saveToken(any()));
    });

    test('maps a duplicate sign-up to EmailAlreadyRegisteredFailure', () async {
      when(
        () => remoteDataSource.postData(
          any(),
          requestBody: any(named: 'requestBody'),
        ),
      ).thenThrow(const ServerException(message: 'conflict', statusCode: 409));

      final result = await repository.registerPassenger(
        name: 'Ana Cruz',
        email: 'passenger@example.com',
        phone: '+639171234567',
        password: 'password123',
      );

      expect(
        result,
        const Err<SignUpResult, Failure>(EmailAlreadyRegisteredFailure()),
      );
    });

    test('reports a declined code resend as a server failure', () async {
      when(
        () => remoteDataSource.postJson(
          AccountAuthEndpoints.requestOtp,
          requestBody: {'email': 'passenger@example.com'},
        ),
      ).thenAnswer((_) async => {'success': false});

      final result = await repository.requestVerificationCode(
        email: 'passenger@example.com',
      );

      expect(
        result,
        const Err<void, Failure>(
          ServerFailure('Could not send a new code. Try again.'),
        ),
      );
    });
  });

  group('saved profile name', () {
    Future<Map<String, String>> signInWithName(
      String incomingName, {
      required String cachedName,
    }) async {
      when(() => secureSessionService.readProfile('42'))
          .thenAnswer((_) async => {'name': cachedName});
      when(
        () => remoteDataSource.postData(
          any(),
          requestBody: any(named: 'requestBody'),
        ),
      ).thenAnswer(
        (_) async => {
          'token': 'jwt-token',
          'refreshToken': 'refresh-jwt-token',
          'user': {
            'id': '42',
            'name': incomingName,
            'email': 'passenger@example.com',
          },
        },
      );

      await repository.authenticate(
        email: 'passenger@example.com',
        password: 'password123',
      );
      return verify(() => secureSessionService.saveProfile('42', captureAny()))
              .captured
              .single
          as Map<String, String>;
    }

    test(
      'keeps a cached real name when the account only has an email',
      () async {
        final profile = await signInWithName(
          'passenger@example.com',
          cachedName: 'Ana Cruz',
        );

        expect(profile['name'], 'Ana Cruz');
      },
    );

    test('uses the account name when it is a real name', () async {
      final profile = await signInWithName('Ana Reyes', cachedName: 'Ana Cruz');

      expect(profile['name'], 'Ana Reyes');
    });

    test('replaces a cached email-like name', () async {
      final profile = await signInWithName(
        '',
        cachedName: 'passenger@example.com',
      );

      expect(profile['name'], '');
    });
  });

  group('AuthRepository.signInWithGoogle', () {
    test('asks for a profile when the account is new', () async {
      when(
        () => remoteDataSource.postData(
          AuthEndpoints.google,
          requestBody: {'id_token': 'id-token', 'role': 'passenger'},
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'needsProfile': true,
          'email': 'ana@example.com',
          'name': 'Ana Cruz',
        },
      );

      final result = await repository.signInWithGoogle(idToken: 'id-token');

      expect(
        result,
        const Ok<GoogleSignInOutcome, Failure>(
          GoogleProfileNeeded(email: 'ana@example.com', name: 'Ana Cruz'),
        ),
      );
      verifyNever(() => secureSessionService.saveToken(any()));
    });

    test('sends the profile and remembers the session', () async {
      when(
        () => remoteDataSource.postData(
          AuthEndpoints.google,
          requestBody: {
            'id_token': 'id-token',
            'role': 'passenger',
            'name': 'Ana Cruz',
            'phone': '+639171234567',
          },
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'token': 'access',
          'refreshToken': 'refresh',
          'user': <String, dynamic>{
            'id': 5,
            'name': 'Ana Cruz',
            'email': 'ana@example.com',
          },
        },
      );

      final result = await repository.signInWithGoogle(
        idToken: 'id-token',
        name: 'Ana Cruz',
        phone: '+639171234567',
      );

      expect(result.isOk, isTrue);
      verify(() => secureSessionService.configurePersistence(rememberMe: true))
          .called(1);
      verify(() => secureSessionService.saveToken('access')).called(1);
    });

    test('names the driver app when the email is a driver account', () async {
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
            'This email belongs to a driver account. Use the driver app.',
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
