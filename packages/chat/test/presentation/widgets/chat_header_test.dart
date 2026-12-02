import 'package:chat/chat.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.main,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('the subtitle swaps the vehicle for live status', (tester) async {
    Future<void> show({bool typing = false, bool reconnecting = false}) =>
        tester.pumpWidget(
          _host(
            ChatHeader(
              name: 'alex',
              vehicle: 'ABC 123 · Motorcycle',
              isPeerTyping: typing,
              isReconnecting: reconnecting,
            ),
          ),
        );

    await show();
    expect(find.text('A'), findsOneWidget);
    expect(find.text('ABC 123 · Motorcycle'), findsOneWidget);

    await show(typing: true);
    await tester.pumpAndSettle();
    expect(find.text('typing…'), findsOneWidget);
    expect(find.text('ABC 123 · Motorcycle'), findsNothing);

    await show(reconnecting: true);
    await tester.pumpAndSettle();
    expect(find.text('Reconnecting…'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the typing row grows in and folds away', (tester) async {
    Future<void> show(bool visible) => tester.pumpWidget(
      _host(ChatTypingRow(isVisible: visible, peerName: 'Alex')),
    );

    await show(false);
    expect(find.byType(AppChatTypingIndicator), findsNothing);

    await show(true);
    await tester.pump(const Duration(milliseconds: 60));
    final growing = tester.getSize(find.byType(ChatTypingRow)).height;
    await tester.pump(const Duration(milliseconds: 300));
    final grown = tester.getSize(find.byType(ChatTypingRow)).height;
    expect(growing, lessThan(grown));
    expect(find.bySemanticsLabel('Alex is typing'), findsOneWidget);

    await show(false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AppChatTypingIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
