import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpLayout(WidgetTester tester, {int fields = 1}) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AppAuthLayout(
          title: 'Reset password',
          description: 'Enter your email.',
          footer: FilledButton(
            key: const ValueKey<String>('footer'),
            onPressed: () {},
            child: const Text('Send code'),
          ),
          children: [
            for (var i = 0; i < fields; i++)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: TextField(),
              ),
          ],
        ),
      ),
    );
  }

  testWidgets('the footer spans the content width at the bottom', (
    tester,
  ) async {
    await pumpLayout(tester);
    final footer = tester.getRect(find.byKey(const ValueKey('footer')));
    final field = tester.getRect(find.byType(TextField));

    expect(footer.width, field.width);
    expect(footer.left, field.left);
    expect(footer.bottom, greaterThan(560));
  });

  testWidgets('the footer keeps its width below a long form', (tester) async {
    await pumpLayout(tester, fields: 12);
    final footer = find.byKey(const ValueKey('footer'), skipOffstage: false);
    await tester.ensureVisible(footer);
    await tester.pumpAndSettle();

    expect(
      tester.getRect(footer).width,
      tester.getRect(find.byType(TextField).first).width,
    );
  });

  testWidgets('gives filled and outlined buttons the same corners', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AppAuthLayout(
          title: 'Sign in',
          description: 'Welcome back',
          children: [
            FilledButton(onPressed: () {}, child: const Text('Sign in')),
            GoogleSignInButton(onPressed: () {}),
          ],
        ),
      ),
    );

    BorderRadiusGeometry cornersOf(Type button) {
      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(button),
              matching: find.byType(Material),
            )
            .first,
      );
      return (material.shape! as RoundedRectangleBorder).borderRadius;
    }

    expect(cornersOf(OutlinedButton), cornersOf(FilledButton));
    expect(cornersOf(OutlinedButton), BorderRadius.circular(AppRadius.md));
  });

  testWidgets('shows the picture only when the screen has room', (
    tester,
  ) async {
    const picture = ValueKey<String>('picture');
    Future<void> show({required double height, double keyboard = 0}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(390, height),
              viewInsets: EdgeInsets.only(bottom: keyboard),
            ),
            child: const AppAuthLayout(
              title: 'Sign in',
              description: 'Sign in to ride.',
              picture: SizedBox(key: picture, width: 120, height: 112),
              children: [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(height: 844);
    expect(find.byKey(picture), findsOneWidget);
    await show(height: 844, keyboard: 300);
    expect(find.byKey(picture), findsNothing);
    await show(height: 640);
    expect(find.byKey(picture), findsNothing);
  });
}
