import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/home/presentation/widgets/recent_ride_history_empty_state.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('packages/design_system/ProductSans');
    for (final name in ['Regular', 'Bold']) {
      loader.addFont(
        File('../../packages/design_system/assets/fonts/Product_Sans_$name.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    }
    await loader.load();
  });

  testWidgets('fits the space Home has on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final isGuest in [true, false]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: Align(
              child: SizedBox(
                width: 312,
                height: 268,
                child: RecentRideHistoryEmptyState(isGuest: isGuest),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final scroll in tester.stateList<ScrollableState>(
        find.byType(Scrollable),
      )) {
        expect(scroll.position.maxScrollExtent, 0);
      }
    }
  });

  testWidgets('explains that activity is unavailable in guest mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: RecentRideHistoryEmptyState(isGuest: true)),
      ),
    );

    expect(find.text('Your trips, in one place'), findsOneWidget);
    expect(
      find.text(
        'Sign in or create an account to book rides and keep your trip history here.',
      ),
      findsOneWidget,
    );
    expect(find.text('No recent trips yet'), findsNothing);
  });

  testWidgets('keeps the empty-history copy for signed-in passengers', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: RecentRideHistoryEmptyState(isGuest: false)),
      ),
    );

    expect(find.text('No recent trips yet'), findsOneWidget);
    expect(
      find.text('Your recent ride history will appear here.'),
      findsOneWidget,
    );
    expect(find.text('Your trips, in one place'), findsNothing);
  });
}
