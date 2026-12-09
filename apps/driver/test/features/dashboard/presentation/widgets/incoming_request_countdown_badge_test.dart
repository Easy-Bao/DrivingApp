import 'package:driver/src/features/dashboard/presentation/widgets/incoming_request_countdown_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('announces the countdown only at 10 and 5 seconds', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final start = DateTime(2026, 12, 9, 12);
    final clock = ValueNotifier<DateTime>(start);
    addTearDown(clock.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: IncomingRequestCountdownBadge(
            clock: clock,
            expiry: start.add(const Duration(seconds: 12)),
          ),
        ),
      ),
    );

    final announced = <int>[];
    for (var remaining = 12; remaining >= 0; remaining--) {
      clock.value = start.add(Duration(seconds: 12 - remaining));
      await tester.pump();
      final node = tester.getSemantics(
        find.bySemanticsLabel('$remaining seconds remaining'),
      );
      if (node.flagsCollection.isLiveRegion) announced.add(remaining);
    }

    expect(announced, <int>[10, 5]);
    semantics.dispose();
  });
}
