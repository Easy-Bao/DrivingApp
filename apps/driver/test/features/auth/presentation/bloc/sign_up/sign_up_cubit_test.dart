import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:driver/src/features/auth/domain/entities/sign_up_result.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_up/sign_up_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  Future<void> submit(
    SignUpCubit cubit, {
    String email = 'Driver@Example.com',
  }) => cubit.submit(
    name: ' Test D. Driver ',
    email: email,
    phone: '+639171234567',
    password: 'secret-password',
    vehicleType: 'Tricycle',
    plateNumber: 'abc 123',
  );

  test('rejects invalid details without calling the repository', () async {
    final cubit = SignUpCubit(repository);
    addTearDown(cubit.close);

    await submit(cubit, email: 'driver@invalid');

    expect(cubit.state, const SignUpFailure('Enter a valid email address.'));
    verifyZeroInteractions(repository);
  });

  test('normalizes details before registering', () async {
    const credentials = AuthCredentials(
      driverId: '42',
      driverName: 'Test D. Driver',
      driverEmail: 'driver@example.com',
      vehicleType: 'Tricycle',
      plateNumber: 'ABC 123',
      rating: 0,
    );
    when(
      () => repository.register(
        name: any(named: 'name'),
        email: any(named: 'email'),
        phone: any(named: 'phone'),
        password: any(named: 'password'),
        vehicleType: any(named: 'vehicleType'),
        plateNumber: any(named: 'plateNumber'),
      ),
    ).thenAnswer((_) async => const Ok(SignUpAuthenticated(credentials)));
    final cubit = SignUpCubit(repository);
    addTearDown(cubit.close);

    await submit(cubit);

    expect(cubit.state, const SignUpSuccess(credentials));
    verify(
      () => repository.register(
        name: 'Test D. Driver',
        email: 'driver@example.com',
        phone: '+639171234567',
        password: 'secret-password',
        vehicleType: 'Tricycle',
        plateNumber: 'ABC 123',
      ),
    ).called(1);
  });

  test('asks for the emailed code when the account is pending', () async {
    when(
      () => repository.register(
        name: any(named: 'name'),
        email: any(named: 'email'),
        phone: any(named: 'phone'),
        password: any(named: 'password'),
        vehicleType: any(named: 'vehicleType'),
        plateNumber: any(named: 'plateNumber'),
      ),
    ).thenAnswer(
      (_) async =>
          const Ok(SignUpVerificationRequired(email: 'driver@example.com')),
    );
    final cubit = SignUpCubit(repository);
    addTearDown(cubit.close);

    await submit(cubit);

    expect(cubit.state, const SignUpNeedsVerification('driver@example.com'));
  });

  test('normalizes local mobile numbers inside SignUpCubit', () async {
    when(
      () => repository.register(
        name: any(named: 'name'),
        email: any(named: 'email'),
        phone: any(named: 'phone'),
        password: any(named: 'password'),
        vehicleType: any(named: 'vehicleType'),
        plateNumber: any(named: 'plateNumber'),
      ),
    ).thenAnswer(
      (_) async =>
          const Ok(SignUpVerificationRequired(email: 'driver@example.com')),
    );
    final cubit = SignUpCubit(repository);
    addTearDown(cubit.close);

    await cubit.submit(
      name: 'Test D. Driver',
      email: 'driver@example.com',
      phone: '09171234567',
      password: 'secret-password',
      vehicleType: 'Tricycle',
      plateNumber: 'abc 123',
    );

    verify(
      () => repository.register(
        name: 'Test D. Driver',
        email: 'driver@example.com',
        phone: '+639171234567',
        password: 'secret-password',
        vehicleType: 'Tricycle',
        plateNumber: 'ABC 123',
      ),
    ).called(1);
  });

  test('rejects passwords longer than 72 bytes', () async {
    final cubit = SignUpCubit(repository);
    addTearDown(cubit.close);

    await cubit.submit(
      name: 'Test D. Driver',
      email: 'driver@example.com',
      phone: '09171234567',
      password: 'a' * 73,
      vehicleType: 'Tricycle',
      plateNumber: 'ABC 123',
    );

    expect(cubit.state, const SignUpFailure('Use 72 characters or fewer.'));
    verifyZeroInteractions(repository);
  });
}
