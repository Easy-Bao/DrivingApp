import 'package:bloc_test/bloc_test.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_in/sign_in_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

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
}
