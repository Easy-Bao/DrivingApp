import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/presentation/widgets/account_profile_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> show(WidgetTester tester, AccountSnapshot account) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: AccountProfileHeader(account: account, onTap: () {}),
          ),
        ),
      );

  testWidgets('shows the email instead of asking for a missing number', (
    tester,
  ) async {
    await show(
      tester,
      const AccountSnapshot(name: 'Bao Driver', email: 'bao@example.com'),
    );

    expect(find.text('bao@example.com'), findsOneWidget);
    expect(find.text('Add your mobile number'), findsNothing);
  });

  testWidgets('shows the phone number when there is one', (tester) async {
    await show(
      tester,
      const AccountSnapshot(
        name: 'Bao Driver',
        phone: '+639170000001',
        email: 'bao@example.com',
      ),
    );

    expect(find.text('+639170000001'), findsOneWidget);
    expect(find.text('bao@example.com'), findsNothing);
  });

  testWidgets('exposes semantic tap activation for screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var tapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: AccountProfileHeader(
            account: const AccountSnapshot(
              name: 'Bao Driver',
              email: 'bao@example.com',
            ),
            onTap: () => tapped++,
          ),
        ),
      ),
    );

    tester.semantics.tap(
      find.semantics.byLabel('Bao Driver. View personal details'),
    );
    await tester.pump();

    expect(tapped, 1);
    semantics.dispose();
  });
}
