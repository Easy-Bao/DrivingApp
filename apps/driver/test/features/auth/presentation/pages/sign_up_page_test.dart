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

Future<void> _submit(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final button = find.byKey(const ValueKey<String>('driver-signup-submit'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _chooseVehicle(WidgetTester tester, String type) async {
  expect(find.byType(AppVehiclePicture), findsNWidgets(2));
  await tester.ensureVisible(_field('vehicleType-$type'));
  await tester.pumpAndSettle();
  await tester.tap(_field('vehicleType-$type'));
  await tester.pumpAndSettle();
}

Future<void> _fillAbout(
  WidgetTester tester, {
  String phone = '09171234567',
}) async {
  await tester.enterText(_field('name'), 'Juan D. Driver');
  await tester.enterText(_field('phone'), phone);
  await _submit(tester);
}

Future<void> _fillSignIn(WidgetTester tester) async {
  await tester.enterText(_field('email'), 'Juan@Example.com');
  await tester.enterText(_field('password'), 'secret-password');
  await _submit(tester);
}

Future<void> _fillVehicle(WidgetTester tester) async {
  await _chooseVehicle(tester, 'Bao Bao');
  await tester.enterText(_field('plateNumber'), 'abc 123');
  await _submit(tester);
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

  void registerFailsWith(String message) => when(
    () => repository.register(
      name: 'Juan D. Driver',
      email: 'juan@example.com',
      phone: '+639171234567',
      password: 'secret-password',
      vehicleType: 'Bao Bao',
      plateNumber: 'ABC 123',
    ),
  ).thenAnswer((_) async => Err(BusinessRuleFailure(message)));

  testWidgets('each step must be complete before the next one', (tester) async {
    await pumpPage(tester);
    expect(find.bySemanticsLabel('Step 1 of 3: About you'), findsOneWidget);
    await _submit(tester);
    expect(find.text('Enter your full name.'), findsOneWidget);
    expect(find.text('Enter your mobile number.'), findsOneWidget);

    await _fillAbout(tester);
    expect(find.bySemanticsLabel('Step 2 of 3: Sign-in'), findsOneWidget);
    await _submit(tester);
    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Use at least 8 characters.'), findsOneWidget);

    await _fillSignIn(tester);
    expect(find.bySemanticsLabel('Step 3 of 3: Vehicle'), findsOneWidget);
    await _submit(tester);
    expect(find.text('Choose your vehicle type.'), findsOneWidget);
    expect(find.text('Enter your plate number.'), findsOneWidget);
    verifyZeroInteractions(repository);
  });

  testWidgets('sends the details of every step and shows a refusal', (
    tester,
  ) async {
    registerFailsWith('This email or phone number is already registered.');

    await pumpPage(tester);
    await _fillAbout(tester, phone: '0917 123 4567');
    await _fillSignIn(tester);
    await _fillVehicle(tester);

    expect(
      find.text('This email or phone number is already registered.'),
      findsOneWidget,
    );
  });

  testWidgets('clears the refusal once a field is edited', (tester) async {
    registerFailsWith('Already registered.');

    await pumpPage(tester);
    await _fillAbout(tester);
    await _fillSignIn(tester);
    await _fillVehicle(tester);
    expect(find.text('Already registered.'), findsOneWidget);

    await tester.enterText(_field('plateNumber'), 'ABC 1235');
    await tester.pumpAndSettle();

    expect(find.text('Already registered.'), findsNothing);
  });

  testWidgets('back returns to the previous step and keeps the answers', (
    tester,
  ) async {
    await pumpPage(tester);
    await _fillAbout(tester);
    await _fillSignIn(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Step 2 of 3: Sign-in'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Step 1 of 3: About you'), findsOneWidget);
    expect(find.text('Juan D. Driver'), findsOneWidget);
    await _submit(tester);
    expect(
      tester.widget<TextField>(_field('password')).controller!.text,
      'secret-password',
    );
  });

  testWidgets('shows which password rules are met while typing', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester);
    await _fillAbout(tester);

    void expectRules({required bool long, required bool hard}) {
      expect(
        tester.getSemantics(find.text('At least 8 characters')),
        isSemantics(isChecked: long),
      );
      expect(
        tester.getSemantics(
          find.text('Not a common word, or your name, email or number'),
        ),
        isSemantics(isChecked: hard),
      );
    }

    expectRules(long: false, hard: false);
    await tester.enterText(_field('password'), 'password123');
    await tester.pumpAndSettle();
    expectRules(long: true, hard: false);
    await tester.enterText(_field('password'), 'JuanDriver1');
    await tester.pumpAndSettle();
    expectRules(long: true, hard: false);
    await tester.enterText(_field('password'), 'blue river stone');
    await tester.pumpAndSettle();
    expectRules(long: true, hard: true);
    semantics.dispose();
  });

  testWidgets('offers only Bao Bao and Tricycle as vehicle types', (
    tester,
  ) async {
    await pumpPage(tester);
    await _fillAbout(tester);
    await _fillSignIn(tester);

    expect(find.text('Bao Bao'), findsOneWidget);
    expect(find.text('Tricycle'), findsOneWidget);
  });

  testWidgets('keeps only digits in the mobile number', (tester) async {
    await pumpPage(tester);
    await tester.enterText(_field('phone'), '0917-123 4567');

    expect(
      tester.widget<TextField>(_field('phone')).controller!.text,
      '09171234567',
    );
  });

  testWidgets('explains what is needed and links the terms before finishing', (
    tester,
  ) async {
    await pumpPage(tester);
    expect(find.textContaining('100 welcome credits'), findsOneWidget);
    expect(
      find.text(
        'Include your middle initial, as shown on your driver’s license.',
      ),
      findsOneWidget,
    );
    expect(_field('sign-in'), findsOneWidget);

    await _fillAbout(tester);
    await _fillSignIn(tester);

    await tester.scrollUntilVisible(
      _field('terms'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(_field('terms'), findsOneWidget);
    expect(_field('privacy'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpPage(tester);
    await _fillAbout(tester);
    await _fillSignIn(tester);

    expect(find.bySemanticsLabel('Step 3 of 3: Vehicle'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('finishes a Google account without email or password', (
    tester,
  ) async {
    when(
      () => repository.signInWithGoogle(
        idToken: 'id-token',
        name: 'Juan D. Driver',
        phone: '+639171234567',
        vehicleType: 'Bao Bao',
        plateNumber: 'ABC 123',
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
            name: 'Juan D. Driver',
          ),
        ),
      ),
    );

    expect(find.text('Finish your driver account'), findsOneWidget);
    expect(_field('email'), findsNothing);
    expect(_field('password'), findsNothing);
    expect(find.bySemanticsLabel('Step 1 of 2: About you'), findsOneWidget);
    await tester.enterText(_field('phone'), '09171234567');
    await _submit(tester);
    await _fillVehicle(tester);

    expect(
      find.text('This phone number is already registered.'),
      findsOneWidget,
    );
  });
}
