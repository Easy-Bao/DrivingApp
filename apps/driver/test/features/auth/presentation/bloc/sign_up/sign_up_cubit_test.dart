import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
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
    name: ' Test Driver ',
    email: email,
    phone: '+639171234567',
    password: 'secret-password',
    vehicleType: 'Tricycle',
    plateNumber: 'abc 1234',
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
      driverName: 'Test Driver',
      driverEmail: 'driver@example.com',
      vehicleType: 'Tricycle',
      plateNumber: 'ABC 1234',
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
    ).thenAnswer((_) async => const Ok(credentials));
    final cubit = SignUpCubit(repository);
    addTearDown(cubit.close);

    await submit(cubit);

    expect(cubit.state, const SignUpSuccess(credentials));
    verify(
      () => repository.register(
        name: 'Test Driver',
        email: 'driver@example.com',
        phone: '+639171234567',
        password: 'secret-password',
        vehicleType: 'Tricycle',
        plateNumber: 'ABC 1234',
      ),
    ).called(1);
  });
}
