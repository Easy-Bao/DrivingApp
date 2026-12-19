import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:passenger/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:passenger/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:passenger/src/features/auth/presentation/bloc/sign_in/sign_in_bloc.dart';

class _AuthRepository extends Mock implements AuthRepository {}

class _GoogleIdTokenSource extends Mock implements GoogleIdTokenSource {}

const _credentials = AuthCredentials(
  passengerId: '5',
  passengerName: 'Ana Cruz',
  passengerEmail: 'ana@example.com',
  passengerPhone: '+639171234567',
  token: 'access',
  refreshToken: 'refresh',
);

void main() {
  late _AuthRepository repository;
  late _GoogleIdTokenSource google;

  setUp(() {
    repository = _AuthRepository();
    google = _GoogleIdTokenSource();
  });

  SignInBloc build() => SignInBloc(repository, googleIdTokenSource: google);

  blocTest<SignInBloc, SignInState>(
    'signs an existing passenger in',
    setUp: () {
      when(() => google.pickAccount()).thenAnswer((_) async => 'id-token');
      when(() => repository.signInWithGoogle(idToken: 'id-token'))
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
    'asks a new passenger for their profile with the same ID token',
    setUp: () {
      when(() => google.pickAccount()).thenAnswer((_) async => 'id-token');
      when(() => repository.signInWithGoogle(idToken: 'id-token')).thenAnswer(
        (_) async => const Ok(
          GoogleProfileNeeded(email: 'ana@example.com', name: 'Ana Cruz'),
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
          email: 'ana@example.com',
          name: 'Ana Cruz',
        ),
      ),
    ],
  );

  blocTest<SignInBloc, SignInState>(
    'returns to the form when the picker is closed',
    setUp: () => when(() => google.pickAccount()).thenAnswer((_) async => null),
    build: build,
    act: (bloc) => bloc.add(const SignInWithGoogleRequested()),
    expect: () => const <SignInState>[
      SignInLoading(viaGoogle: true),
      SignInInitial(),
    ],
    verify: (_) => verifyZeroInteractions(repository),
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
}
