import 'package:bloc_test/bloc_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/auth/domain/entities/sign_up_result.dart';
import 'package:passenger/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:passenger/src/features/auth/presentation/bloc/sign_up/sign_up_bloc.dart';

class _AuthRepository extends Mock implements AuthRepository {}

void main() {
  final repository = _AuthRepository();

  blocTest<SignUpBloc, SignUpState>(
    'registers with the same lowercase email used by sign-in and OTP',
    build: () {
      when(
        () => repository.registerPassenger(
          name: 'Ana Cruz',
          email: 'ana@example.com',
          phone: '+639171234567',
          password: 'password123',
        ),
      ).thenAnswer(
        (_) async => const Ok<SignUpResult, Failure>(
          SignUpVerificationRequired(email: 'ana@example.com'),
        ),
      );
      return SignUpBloc(repository);
    },
    act: (bloc) => bloc.add(
      const SignUpSubmitted(
        name: ' Ana Cruz ',
        email: ' Ana@Example.com ',
        phone: '+639171234567',
        password: 'password123',
      ),
    ),
    expect: () => const [
      SignUpLoading(),
      SignUpNeedsVerification('ana@example.com'),
    ],
  );
}
