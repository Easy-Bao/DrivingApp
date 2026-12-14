import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:driver/src/features/auth/presentation/bloc/verify_email/verify_email_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

const _credentials = AuthCredentials(
  driverId: '9',
  driverName: 'New Driver',
  driverEmail: 'driver@example.com',
  vehicleType: 'Tricycle',
  plateNumber: 'ABC 1234',
  rating: 0,
);

void main() {
  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('rejects a short code without calling the repository', () async {
    final bloc = VerifyEmailBloc(repository);
    addTearDown(bloc.close);

    bloc.add(
      const VerifyEmailSubmitted(email: 'driver@example.com', code: '12'),
    );
    await settle();

    expect(bloc.state, isA<VerifyEmailFailure>());
    verifyZeroInteractions(repository);
  });

  test('verifies a normalized email and code', () async {
    when(
      () => repository.verifyEmailCode(
        email: 'driver@example.com',
        code: '123456',
      ),
    ).thenAnswer((_) async => const Ok(_credentials));
    final bloc = VerifyEmailBloc(repository);
    addTearDown(bloc.close);

    bloc.add(
      const VerifyEmailSubmitted(
        email: ' Driver@Example.com ',
        code: ' 123456 ',
      ),
    );
    await settle();
    await settle();

    expect(bloc.state, const VerifyEmailSuccess());
  });

  test('shows the failure message when the code is rejected', () async {
    when(
      () => repository.verifyEmailCode(
        email: any(named: 'email'),
        code: any(named: 'code'),
      ),
    ).thenAnswer(
      (_) async => const Err(InvalidVerificationCodeFailure('Wrong code.')),
    );
    final bloc = VerifyEmailBloc(repository);
    addTearDown(bloc.close);

    bloc.add(
      const VerifyEmailSubmitted(email: 'driver@example.com', code: '000000'),
    );
    await settle();
    await settle();

    expect(bloc.state, isA<VerifyEmailFailure>());
    expect((bloc.state as VerifyEmailFailure).message, 'Wrong code.');
  });

  test('waits for the cooldown before sending a new code', () async {
    final bloc = VerifyEmailBloc(repository);
    addTearDown(bloc.close);

    bloc.add(const VerifyEmailTimerStarted());
    await settle();
    bloc.add(const VerifyEmailResendRequested('driver@example.com'));
    await settle();

    expect(bloc.state.canResend, isFalse);
    verifyNever(
      () => repository.requestVerificationCode(email: any(named: 'email')),
    );
  });

  test('sends a new code once the cooldown is over', () async {
    when(() => repository.requestVerificationCode(email: 'driver@example.com'))
        .thenAnswer((_) async => const Ok(null));
    final bloc = VerifyEmailBloc(repository);
    addTearDown(bloc.close);

    bloc.add(const VerifyEmailTimerTicked(0));
    await settle();
    bloc.add(const VerifyEmailResendRequested('Driver@Example.com'));
    await settle();
    await settle();

    verify(
      () => repository.requestVerificationCode(email: 'driver@example.com'),
    ).called(1);
    expect(bloc.state.secondsRemaining, VerifyEmailBloc.resendCooldownSeconds);
  });
}
