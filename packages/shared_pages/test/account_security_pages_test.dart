import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_pages/shared_pages.dart';

Widget _app(Widget home) =>
    MaterialApp(theme: ThemeData(useMaterial3: true), home: home);

Finder _field(String key) => find.descendant(
  of: find.byKey(ValueKey<String>(key)),
  matching: find.byType(TextField),
);

void main() {
  group('change password', () {
    testWidgets('checks the form before sending', (tester) async {
      var sent = 0;
      await tester.pumpWidget(
        _app(
          AppChangePasswordPage(
            onBack: () {},
            onSubmit: (_, _) async {
              sent++;
              return null;
            },
            onChanged: () {},
          ),
        ),
      );
      final submit = find.byKey(
        const ValueKey<String>('change-password-submit'),
      );

      await tester.tap(submit);
      await tester.pump();
      expect(find.text('Enter your current password.'), findsOneWidget);

      await tester.enterText(_field('change-password-current'), 'old-pass1');
      await tester.enterText(_field('change-password-new'), 'short');
      await tester.tap(submit);
      await tester.pump();
      expect(find.text('Use at least 8 characters.'), findsOneWidget);

      await tester.enterText(_field('change-password-new'), 'new-pass12');
      await tester.enterText(_field('change-password-confirm'), 'other-pass');
      await tester.tap(submit);
      await tester.pump();
      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(sent, 0);
    });

    testWidgets('shows a failure and finishes after success', (tester) async {
      final answers = <String?>['Your current password is incorrect.', null];
      final sent = <(String, String)>[];
      var changed = 0;
      await tester.pumpWidget(
        _app(
          AppChangePasswordPage(
            onBack: () {},
            onSubmit: (current, next) async {
              sent.add((current, next));
              return answers.removeAt(0);
            },
            onChanged: () => changed++,
          ),
        ),
      );
      await tester.enterText(_field('change-password-current'), 'old-pass1');
      await tester.enterText(_field('change-password-new'), 'new-pass12');
      await tester.enterText(_field('change-password-confirm'), 'new-pass12');
      final submit = find.byKey(
        const ValueKey<String>('change-password-submit'),
      );

      await tester.tap(submit);
      await tester.pump();
      expect(find.text('Your current password is incorrect.'), findsOneWidget);
      expect(changed, 0);

      await tester.tap(submit);
      await tester.pump();
      expect(sent, [('old-pass1', 'new-pass12'), ('old-pass1', 'new-pass12')]);
      expect(changed, 1);
    });
  });

  group('delete account', () {
    Future<void> open(
      WidgetTester tester, {
      required Future<String?> Function(String) onSubmit,
      required VoidCallback onDeleted,
    }) => tester.pumpWidget(
      _app(
        AppDeleteAccountPage(
          onBack: () {},
          onSubmit: onSubmit,
          onDeleted: onDeleted,
        ),
      ),
    );

    testWidgets('needs a password and a confirmation', (tester) async {
      final sent = <String>[];
      var deleted = 0;
      await open(
        tester,
        onSubmit: (password) async {
          sent.add(password);
          return null;
        },
        onDeleted: () => deleted++,
      );
      final submit = find.byKey(
        const ValueKey<String>('delete-account-submit'),
      );

      await tester.tap(submit);
      await tester.pump();
      expect(find.text('Enter your password.'), findsOneWidget);

      await tester.enterText(_field('delete-account-password'), 'secret-pw');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(sent, isEmpty);

      await tester.tap(submit);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('delete-account-confirm')),
      );
      // The app leaves the page on success, so the spinner keeps running.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(sent, ['secret-pw']);
      expect(deleted, 1);
    });

    testWidgets('shows why deletion was refused', (tester) async {
      var deleted = 0;
      await open(
        tester,
        onSubmit: (_) async => 'Finish or cancel your current ride first.',
        onDeleted: () => deleted++,
      );
      await tester.enterText(_field('delete-account-password'), 'secret-pw');
      await tester.tap(
        find.byKey(const ValueKey<String>('delete-account-submit')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('delete-account-confirm')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Finish or cancel your current ride first.'),
        findsOneWidget,
      );
      expect(deleted, 0);
    });
  });
}
