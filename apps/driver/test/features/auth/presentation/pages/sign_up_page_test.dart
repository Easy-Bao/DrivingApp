import 'package:design_system/design_system.dart';
import 'package:driver/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_up/sign_up_cubit.dart';
import 'package:driver/src/features/auth/presentation/pages/sign_up_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

Finder _field(String name) =>
    find.byKey(ValueKey<String>('driver-signup-$name'));

Future<void> _chooseVehicle(WidgetTester tester, String type) async {
  await tester.ensureVisible(_field('vehicleType'));
  await tester.pumpAndSettle();
  await tester.tap(_field('vehicleType'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(type).last);
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester) async {
  final button = find.byKey(const ValueKey<String>('driver-signup-submit'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  Future<void> pumpPage(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.main,
      home: SignUpPage(cubit: SignUpCubit(repository)),
    ),
  );

  testWidgets('requires every field before creating the account', (
    tester,
  ) async {
    await pumpPage(tester);
    await _submit(tester);

    expect(find.text('Enter your full name.'), findsOneWidget);
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    expect(find.text('Choose your vehicle type.'), findsOneWidget);
    verifyNever(
      () => repository.register(
        name: any(named: 'name'),
        email: any(named: 'email'),
        phone: any(named: 'phone'),
        password: any(named: 'password'),
        vehicleType: any(named: 'vehicleType'),
        plateNumber: any(named: 'plateNumber'),
      ),
    );
  });

  testWidgets('normalizes the mobile number and shows server failures', (
    tester,
  ) async {
    when(
      () => repository.register(
        name: 'Juan Driver',
        email: 'juan@example.com',
        phone: '+639171234567',
        password: 'secret-password',
        vehicleType: 'Bao Bao',
        plateNumber: 'ABC 1234',
      ),
    ).thenAnswer(
      (_) async => const Err(
        BusinessRuleFailure(
          'This email or phone number is already registered.',
        ),
      ),
    );

    await pumpPage(tester);
    await tester.enterText(_field('name'), 'Juan Driver');
    await tester.enterText(_field('email'), 'Juan@Example.com');
    await tester.enterText(_field('phone'), '0917 123 4567');
    await tester.enterText(_field('password'), 'secret-password');
    await _chooseVehicle(tester, 'Bao Bao');
    await tester.enterText(_field('plateNumber'), 'abc 1234');
    await _submit(tester);

    expect(
      find.text('This email or phone number is already registered.'),
      findsOneWidget,
    );
  });

  testWidgets('clears the failure banner once a field is edited', (
    tester,
  ) async {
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
      (_) async => const Err(BusinessRuleFailure('Already registered.')),
    );

    await pumpPage(tester);
    await tester.enterText(_field('name'), 'Juan Driver');
    await tester.enterText(_field('phone'), '09171234567');
    await tester.enterText(_field('email'), 'juan@example.com');
    await tester.enterText(_field('password'), 'secret-password');
    await _chooseVehicle(tester, 'Tricycle');
    await tester.enterText(_field('plateNumber'), 'ABC 1234');
    await _submit(tester);
    expect(find.text('Already registered.'), findsOneWidget);

    await tester.enterText(_field('email'), 'juan2@example.com');
    await tester.pumpAndSettle();

    expect(find.text('Already registered.'), findsNothing);
  });

  testWidgets('offers only Bao Bao and Tricycle as vehicle types', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.ensureVisible(_field('vehicleType'));
    await tester.pumpAndSettle();
    await tester.tap(_field('vehicleType'));
    await tester.pumpAndSettle();

    expect(find.byType(PopupMenuItem<String>), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(PopupMenuItem<String>),
        matching: find.text('Bao Bao'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(PopupMenuItem<String>),
        matching: find.text('Tricycle'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('keeps only digits in the mobile number', (tester) async {
    await pumpPage(tester);
    await tester.enterText(_field('phone'), '0917-123 4567');

    expect(
      tester.widget<TextField>(_field('phone')).controller!.text,
      '09171234567',
    );
  });

  testWidgets(
    'offers terms, privacy policy, guidance, and a way back to sign in',
    (tester) async {
      await pumpPage(tester);

      expect(
        find.byKey(
          const ValueKey<String>('driver-signup-terms'),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('driver-signup-privacy'),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('100 welcome credits', skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text('Match the name on your driver’s license.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('driver-signup-sign-in')),
        findsOneWidget,
      );
      expect(find.text('Use at least 8 characters.'), findsOneWidget);
    },
  );

  testWidgets('finishes a Google account without email or password', (
    tester,
  ) async {
    when(
      () => repository.signInWithGoogle(
        idToken: 'id-token',
        name: 'Juan Driver',
        phone: '+639171234567',
        vehicleType: 'Bao Bao',
        plateNumber: 'ABC 1234',
      ),
    ).thenAnswer(
      (_) async => const Err(
        BusinessRuleFailure('This phone number is already registered.'),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: SignUpPage(
          cubit: SignUpCubit(repository),
          googleDraft: const GoogleSignUpDraft(
            idToken: 'id-token',
            email: 'juan@example.com',
            name: 'Juan Driver',
          ),
        ),
      ),
    );

    expect(find.text('Finish your driver account'), findsOneWidget);
    expect(_field('email'), findsNothing);
    expect(_field('password'), findsNothing);
    await tester.enterText(_field('phone'), '09171234567');
    await _chooseVehicle(tester, 'Bao Bao');
    await tester.enterText(_field('plateNumber'), 'abc 1234');
    await _submit(tester);

    expect(
      find.text('This phone number is already registered.'),
      findsOneWidget,
    );
  });
}
