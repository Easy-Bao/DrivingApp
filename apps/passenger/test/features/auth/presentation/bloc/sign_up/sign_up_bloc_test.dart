import 'package:bloc_test/bloc_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:passenger/src/features/auth/domain/entities/google_sign_in_outcome.dart';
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
          password: 'blue-river-stone',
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
        password: 'blue-river-stone',
      ),
    ),
    expect: () => const [
      SignUpLoading(),
      SignUpNeedsVerification('ana@example.com'),
    ],
  );

  blocTest<SignUpBloc, SignUpState>(
    'finishes a Google account with the trimmed profile',
    build: () {
      when(
        () => repository.signInWithGoogle(
          idToken: 'id-token',
          name: 'Ana Cruz',
          phone: '+639171234567',
        ),
      ).thenAnswer(
        (_) async => const Ok<GoogleSignInOutcome, Failure>(
          GoogleSignedIn(
            AuthCredentials(
              passengerId: '5',
              passengerName: 'Ana Cruz',
              passengerEmail: 'ana@example.com',
              passengerPhone: '+639171234567',
              token: 'access',
            ),
          ),
        ),
      );
      return SignUpBloc(repository);
    },
    act: (bloc) => bloc.add(
      const SignUpGoogleSubmitted(
        draft: GoogleSignUpDraft(
          idToken: 'id-token',
          email: 'ana@example.com',
          name: 'Ana',
        ),
        name: ' Ana Cruz ',
        phone: '+639171234567',
      ),
    ),
    expect: () => const [
      SignUpLoading(),
      SignUpSuccess(
        AuthCredentials(
          passengerId: '5',
          passengerName: 'Ana Cruz',
          passengerEmail: 'ana@example.com',
          passengerPhone: '+639171234567',
          token: 'access',
        ),
      ),
    ],
  );
}
