import 'package:design_system/design_system.dart';
import 'package:driver/src/features/active_ride/presentation/widgets/ride_passenger_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpRow(WidgetTester tester, {VoidCallback? onCall}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(
        body: RidePassengerRow(
          name: 'Ana',
          subtitle: 'Meet at pickup',
          unreadCount: 0,
          onChat: () {},
          onCall: onCall,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('offers a call when the passenger can be called', (tester) async {
    var calls = 0;
    await _pumpRow(tester, onCall: () => calls++);

    final call = find.byTooltip('Call passenger');
    expect(call, findsOneWidget);
    expect(tester.getSize(call).height, greaterThanOrEqualTo(48));
    await tester.tap(call);
    expect(calls, 1);
  });

  testWidgets('hides the call when the passenger cannot be called', (
    tester,
  ) async {
    await _pumpRow(tester);

    expect(find.byTooltip('Call passenger'), findsNothing);
    expect(find.byTooltip('Chat with passenger'), findsOneWidget);
  });
}
