import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_pages/shared_pages.dart';

Widget _app(Widget home) =>
    MaterialApp(theme: ThemeData(useMaterial3: true), home: home);

void main() {
  testWidgets('terms page shows dated sections and goes back', (tester) async {
    var backCount = 0;

    await tester.pumpWidget(
      _app(
        AppTermsOfServicePage(
          onBack: () => backCount++,
          supportEmail: 'help@example.test',
        ),
      ),
    );

    expect(find.text('EasyRide Terms of Service'), findsOneWidget);
    expect(find.text('Effective $legalDocumentsEffectiveDate'), findsOneWidget);
    expect(
      find.text('Fares and cash payment', skipOffstage: false),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Back'));
    expect(backCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('privacy policy explains location and deletion', (tester) async {
    await tester.pumpWidget(_app(AppPrivacyPolicyPage(onBack: () {})));

    expect(find.text('EasyRide Privacy Policy'), findsOneWidget);
    expect(find.text('Location', skipOffstage: false), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('legal copy holds no draft or placeholder wording', () {
    final copy = [
      ...AppTermsOfServicePage.sections,
      ...AppPrivacyPolicyPage.sections,
    ].map((section) => '${section.title} ${section.body}'.toLowerCase());
    for (final text in copy) {
      for (final marker in ['should be presented', 'todo', 'lorem', 'tbd']) {
        expect(text, isNot(contains(marker)));
      }
    }
  });

  testWidgets('help page answers questions and emails support', (tester) async {
    String? emailed;
    await tester.pumpWidget(
      _app(
        AppHelpSupportPage(
          onBack: () {},
          topics: const [(question: 'How do I cancel?', answer: 'Tap Cancel.')],
          supportEmail: 'help@example.test',
          onEmailSupport: (email) async => emailed = email,
        ),
      ),
    );

    await tester.tap(find.text('How do I cancel?'));
    await tester.pumpAndSettle();
    expect(find.text('Tap Cancel.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('help-email-support')));
    expect(emailed, 'help@example.test');
  });

  testWidgets('help page says when no support contact is set', (tester) async {
    await tester.pumpWidget(
      _app(AppHelpSupportPage(onBack: () {}, topics: const [])),
    );

    expect(
      find.text('Support contact is not available in this version.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('help-email-support')),
      findsNothing,
    );
  });
}
