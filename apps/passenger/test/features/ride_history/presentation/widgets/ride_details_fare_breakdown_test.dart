import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/ride_details_sections.dart';

void main() {
  testWidgets('keeps the total fare against the right edge', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: const Scaffold(
          body: SizedBox(
            width: 360,
            child: RideDetailsFareBreakdown(snapshot: null, fare: 20),
          ),
        ),
      ),
    );

    final amount = find.byKey(const ValueKey('receipt-total-fare'));
    final row = find.ancestor(of: amount, matching: find.byType(Row)).first;
    expect(tester.getTopRight(amount).dx, tester.getTopRight(row).dx);
  });

  testWidgets('says the trip is paid in cash without waiting on the driver', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: const Scaffold(
          body: RideDetailsFareBreakdown(snapshot: null, fare: 20),
        ),
      ),
    );

    expect(find.text('Cash payment'), findsOneWidget);
    expect(find.textContaining('confirmation'), findsNothing);
  });
}
