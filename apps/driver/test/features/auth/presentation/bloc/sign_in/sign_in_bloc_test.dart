import 'package:bloc_test/bloc_test.dart';
import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:driver/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_in/sign_in_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockGoogleIdTokenSource extends Mock implements GoogleIdTokenSource {}

const _credentials = AuthCredentials(
  driverId: '7',
  driverName: 'Juan',
  driverEmail: 'juan@example.com',
  vehicleType: 'Bao Bao',
  plateNumber: 'ABC 1234',
  rating: 5,
);

void main() {
  late _MockAuthRepository authRepository;

  setUp(() {
    authRepository = _MockAuthRepository();
  });

  blocTest<SignInBloc, SignInState>(
    'rejects an incomplete email before calling the repository',
    build: () => SignInBloc(authRepository),
    act: (bloc) => bloc.add(
      const SignInSubmitted(email: 'driver@localhost', password: 'password'),
    ),
    expect: () => const [SignInFailure('Enter a valid email address.')],
    verify: (_) => verifyZeroInteractions(authRepository),
  );

  blocTest<SignInBloc, SignInState>(
    'shows a credential error instead of a session-expired message',
    setUp: () {
      when(
        () => authRepository.authenticate(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Err(InvalidCredentialsFailure()));
    },
    build: () => SignInBloc(authRepository),
    act: (bloc) => bloc.add(
      const SignInSubmitted(
        email: ' Passenger@Example.com ',
        password: ' password-with-spaces ',
      ),
    ),
    expect: () => const <SignInState>[
      SignInLoading(),
      SignInFailure('Incorrect email or password.'),
    ],
    verify: (_) {
      verify(
        () => authRepository.authenticate(
          email: 'passenger@example.com',
          password: ' password-with-spaces ',
        ),
      ).called(1);
    },
  );

  group('Google sign-in', () {
    late _MockGoogleIdTokenSource google;

    setUp(() => google = _MockGoogleIdTokenSource());

    SignInBloc build() =>
        SignInBloc(authRepository, googleIdTokenSource: google);

    blocTest<SignInBloc, SignInState>(
      'signs an existing driver in',
      setUp: () {
        when(() => google.pickAccount()).thenAnswer((_) async => 'id-token');
        when(() => authRepository.signInWithGoogle(idToken: 'id-token'))
            .thenAnswer((_) async => const Ok(GoogleSignedIn(_credentials)));
      },
      build: build,
      act: (bloc) => bloc.add(const SignInWithGoogleRequested()),
      expect: () => const <SignInState>[
        SignInLoading(viaGoogle: true),
        SignInSuccess(_credentials),
      ],
    );

    blocTest<SignInBloc, SignInState>(
      'asks a new driver for their profile with the same ID token',
      setUp: () {
        when(() => google.pickAccount()).thenAnswer((_) async => 'id-token');
        when(
          () => authRepository.signInWithGoogle(idToken: 'id-token'),
        ).thenAnswer(
          (_) async => const Ok(
            GoogleProfileNeeded(email: 'new@example.com', name: 'New Driver'),
          ),
        );
      },
      build: build,
      act: (bloc) => bloc.add(const SignInWithGoogleRequested()),
      expect: () => const <SignInState>[
        SignInLoading(viaGoogle: true),
        SignInGoogleProfileNeeded(
          GoogleSignUpDraft(
            idToken: 'id-token',
            email: 'new@example.com',
            name: 'New Driver',
          ),
        ),
      ],
    );

    blocTest<SignInBloc, SignInState>(
      'returns to the form when the picker is closed',
      setUp: () =>
          when(() => google.pickAccount()).thenAnswer((_) async => null),
      build: build,
      act: (bloc) => bloc.add(const SignInWithGoogleRequested()),
      expect: () => const <SignInState>[
        SignInLoading(viaGoogle: true),
        SignInInitial(),
      ],
      verify: (_) => verifyZeroInteractions(authRepository),
    );

    blocTest<SignInBloc, SignInState>(
      'explains when Google sign-in is unavailable',
      setUp: () =>
          when(() => google.pickAccount())
              .thenThrow(const GoogleSignInUnavailableException()),
      build: build,
      act: (bloc) => bloc.add(const SignInWithGoogleRequested()),
      expect: () => const <SignInState>[
        SignInLoading(viaGoogle: true),
        SignInFailure('Google sign-in is unavailable right now.'),
      ],
    );
  });
}
