import 'package:chat/chat.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('photo actions give way to the send button while typing', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var sends = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ChatComposer(
              controller: controller,
              canSendMessage: true,
              isConnected: true,
              isSendingImage: false,
              hintText: 'Message Alex',
              onChanged: (_) {},
              onSend: () => sends++,
              onCameraPressed: () {},
              onGalleryPressed: () {},
            ),
          ),
        ),
      ),
    );

    IconButton sendButton() => tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Send message'),
        matching: find.byType(IconButton),
      ),
    );
    expect(find.text('Message Alex'), findsOneWidget);
    expect(find.byTooltip('Take photo'), findsOneWidget);
    expect(find.byTooltip('Attach photo file'), findsOneWidget);
    expect(sendButton().onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Near the gate');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Take photo'), findsNothing);
    expect(find.byTooltip('Attach photo file'), findsNothing);
    await tester.tap(find.byTooltip('Send message'));
    expect(sends, 1);

    controller.clear();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Take photo'), findsOneWidget);
    expect(sendButton().onPressed, isNull);
    expect(tester.takeException(), isNull);
  });
}
