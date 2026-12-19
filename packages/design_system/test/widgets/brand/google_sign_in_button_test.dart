import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows the Google logo and reports taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GoogleSignInButton(onPressed: () => taps++)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GoogleLogo), findsOneWidget);
    await tester.tap(find.text('Continue with Google'));
    expect(taps, 1);
  });

  testWidgets('shows progress and ignores taps while loading', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoogleSignInButton(onPressed: () => taps++, isLoading: true),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(GoogleLogo), findsNothing);
    await tester.tap(find.text('Continue with Google'));
    expect(taps, 0);
  });
}
