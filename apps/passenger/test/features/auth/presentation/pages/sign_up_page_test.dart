import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:passenger/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:passenger/src/features/auth/domain/entities/session.dart';
import 'package:passenger/src/features/auth/domain/entities/sign_up_result.dart';
import 'package:passenger/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:passenger/src/features/auth/domain/repositories/session_repository.dart';
import 'package:passenger/src/features/auth/domain/validators/phone_number_validator.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/auth/presentation/bloc/sign_up/sign_up_bloc.dart';
import 'package:passenger/src/features/auth/presentation/pages/sign_up_page.dart';
import 'package:passenger/src/features/home/home_routes.dart';

class _AuthRepository extends Mock implements AuthRepository {}

class _SessionRepository extends Mock implements SessionRepository {}

void main() {
  testWidgets(
    'validates registration fields and preserves password visibility',
    (tester) async {
      final repository = _AuthRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: SignUpPage(signUpBloc: SignUpBloc(repository)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your full name.'), findsOneWidget);
      expect(find.text('Enter your phone number.'), findsOneWidget);
      expect(find.text('Enter your email address.'), findsOneWidget);
      expect(find.text('Enter your password.'), findsOneWidget);
      verifyNever(
        () => repository.registerPassenger(
          name: any(named: 'name'),
          email: any(named: 'email'),
          phone: any(named: 'phone'),
          password: any(named: 'password'),
        ),
      );
      await tester.enterText(find.byType(TextField).last, 'new-password');
      await tester.ensureVisible(find.byTooltip('Show password'));
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField).last).obscureText,
        isFalse,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).last).autofillHints,
        contains(AutofillHints.newPassword),
      );
    },
  );

  testWidgets(
    'normalizes mobile number and continues to email verification once',
    (tester) async {
      final repository = _AuthRepository();
      final response = Completer<Result<SignUpResult, Failure>>();
      when(
        () => repository.registerPassenger(
          name: 'Test Passenger',
          email: 'passenger@example.com',
          phone: '+639171234567',
          password: 'new-password',
        ),
      ).thenAnswer((_) => response.future);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => SignUpPage(signUpBloc: SignUpBloc(repository)),
          ),
          GoRoute(
            path: const VerifyOtpRoute().location,
            builder: (_, state) => Scaffold(
              body: Text(
                'Verify ${(state.extra! as VerifyOtpRouteExtra).email}',
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Test Passenger');
      await tester.enterText(find.byType(TextField).at(1), '09171234567');
      await tester.enterText(
        find.byType(TextField).at(2),
        'passenger@example.com',
      );
      await tester.enterText(find.byType(TextField).at(3), 'new-password');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pump();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(
        tester
            .widgetList<TextField>(find.byType(TextField))
            .every((field) => field.enabled == false),
        isTrue,
      );
      tester.widget<TextField>(find.byType(TextField).last).onSubmitted!(
        'new-password',
      );
      await tester.pump();
      verify(
        () => repository.registerPassenger(
          name: 'Test Passenger',
          email: 'passenger@example.com',
          phone: '+639171234567',
          password: 'new-password',
        ),
      ).called(1);
      response.complete(
        const Ok(SignUpVerificationRequired(email: 'passenger@example.com')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Verify passenger@example.com'), findsOneWidget);
    },
  );

  test('validates Philippine mobile number length strictly', () {
    expect(isValidPhMobileNumber('09171234567'), isTrue);
    expect(isValidPhMobileNumber('+639171234567'), isTrue);
    expect(isValidPhMobileNumber('0917 123 4567'), isTrue);
    expect(isValidPhMobileNumber('09'), isFalse);
    expect(isValidPhMobileNumber('0917123456'), isFalse);
    expect(isValidPhMobileNumber('091712345678'), isFalse);
    expect(isValidPhMobileNumber('+6391712345'), isFalse);
  });

  testWidgets('keeps sign-up usable with large text and keyboard insets', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2),
            viewInsets: const EdgeInsets.only(bottom: 240),
          ),
          child: child!,
        ),
        home: SignUpPage(signUpBloc: SignUpBloc(_AuthRepository())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('goes straight home without a confirmation on sign-up success', (
    tester,
  ) async {
    final repository = _AuthRepository();
    final sessionRepository = _SessionRepository();
    when(() => sessionRepository.clearSession())
        .thenAnswer((_) async => const Ok(Session.guest()));
    when(
      () => repository.registerPassenger(
        name: 'Test Passenger',
        email: 'passenger@example.com',
        phone: '+639171234567',
        password: 'new-password',
      ),
    ).thenAnswer(
      (_) async => const Ok(
        SignUpAuthenticated(
          AuthCredentials(
            passengerId: '42',
            passengerName: 'Test Passenger',
            passengerEmail: 'passenger@example.com',
            passengerPhone: '+639171234567',
            token: 'token',
          ),
        ),
      ),
    );
    final sessionBloc = SessionBloc(sessionRepository: sessionRepository);
    addTearDown(sessionBloc.close);

    final router = GoRouter(
      initialLocation: '/signup',
      routes: [
        GoRoute(
          path: '/signup',
          builder: (_, _) => SignUpPage(signUpBloc: SignUpBloc(repository)),
        ),
        GoRoute(
          path: const HomeRoute().location,
          builder: (_, _) => const Scaffold(body: Text('Passenger Home')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      BlocProvider<SessionBloc>.value(
        value: sessionBloc,
        child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Test Passenger');
    await tester.enterText(find.byType(TextField).at(1), '09171234567');
    await tester.enterText(
      find.byType(TextField).at(2),
      'passenger@example.com',
    );
    await tester.enterText(find.byType(TextField).at(3), 'new-password');
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Passenger Home'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('finishes a Google account with only a mobile number', (
    tester,
  ) async {
    final repository = _AuthRepository();
    when(
      () => repository.signInWithGoogle(
        idToken: 'id-token',
        name: 'Ana Cruz',
        phone: '+639171234567',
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
          signUpBloc: SignUpBloc(repository),
          googleDraft: const GoogleSignUpDraft(
            idToken: 'id-token',
            email: 'ana@example.com',
            name: 'Ana Cruz',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Finish signing up'), findsOneWidget);
    expect(find.text('Email'), findsNothing);
    expect(find.text('Password'), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey<String>('passenger-signup-phone')),
      '09171234567',
    );
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(
      find.text('This phone number is already registered.'),
      findsOneWidget,
    );
  });
}
