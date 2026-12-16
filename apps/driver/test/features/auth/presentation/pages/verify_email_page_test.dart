import 'package:design_system/design_system.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:driver/src/features/auth/presentation/bloc/verify_email/verify_email_bloc.dart';
import 'package:driver/src/features/auth/presentation/pages/verify_email_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: VerifyEmailPage(
          email: 'driver@example.com',
          bloc: VerifyEmailBloc(repository),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('names the email and waits for six digits', (tester) async {
    await pumpPage(tester);

    expect(find.textContaining('driver@example.com'), findsWidgets);
    final submit = find.byKey(const ValueKey<String>('driver-verify-submit'));
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(find.textContaining('Resend in'), findsOneWidget);
  });

  testWidgets('shows a rejected code under the field', (tester) async {
    when(
      () => repository.verifyEmailCode(
        email: 'driver@example.com',
        code: '123456',
      ),
    ).thenAnswer(
      (_) async => const Err(InvalidVerificationCodeFailure('Wrong code.')),
    );
    await pumpPage(tester);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey<String>('driver-verify-code')),
        matching: find.byType(EditableText),
      ),
      '123456',
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('driver-verify-submit')),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Wrong code.'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey<String>('driver-verify-code')),
        matching: find.byType(EditableText),
      ),
      '12345',
    );
    await tester.pump();

    expect(find.text('Wrong code.'), findsNothing);
  });

  testWidgets(
    'shows resend failures in an error banner rather than on the code field',
    (tester) async {
      when(
        () => repository.requestVerificationCode(email: 'driver@example.com'),
      ).thenAnswer(
        (_) async =>
            const Err(BusinessRuleFailure('Wait a minute before resending.')),
      );
      await pumpPage(tester);
      await tester.pump(const Duration(seconds: 60));

      await tester.tap(
        find.byKey(const ValueKey<String>('driver-verify-resend')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppErrorBanner), findsOneWidget);
      expect(find.text('Wait a minute before resending.'), findsOneWidget);
      final codeField = tester.widget<AppVerificationCodeField>(
        find.byKey(const ValueKey<String>('driver-verify-code')),
      );
      expect(codeField.errorText, isNull);
    },
  );

  testWidgets('handles an empty email without displaying a broken sentence', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: VerifyEmailPage(email: '', bloc: VerifyEmailBloc(repository)),
      ),
    );
    await tester.pump();

    expect(find.textContaining('to .'), findsNothing);
    expect(find.textContaining('Go back and enter your email'), findsOneWidget);
  });
}
