import 'dart:typed_data';

import 'package:chat/chat.dart';
import 'package:chat/src/presentation/utils/chat_message_grouping.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

ChatMessage _message(String senderId, DateTime createdAt) => ChatMessage(
  id: '$senderId-${createdAt.microsecondsSinceEpoch}',
  text: 'Hello',
  senderId: senderId,
  isFromPeer: senderId != '7',
  createdAt: createdAt,
);

void main() {
  test('groups one sender within two minutes on the same day', () {
    final start = DateTime(2026, 12, 2, 9);
    final first = _message('7', start);
    expect(
      continuesChatGroup(
        first,
        _message('7', start.add(chatMessageGroupWindow)),
      ),
      isTrue,
    );
    expect(
      continuesChatGroup(
        first,
        _message('7', start.add(const Duration(minutes: 3))),
      ),
      isFalse,
    );
    expect(continuesChatGroup(first, _message('8', start)), isFalse);
    final lateNight = _message('7', DateTime(2026, 12, 2, 23, 59));
    expect(
      continuesChatGroup(lateNight, _message('7', DateTime(2026, 12, 3, 0, 0))),
      isFalse,
    );
  });

  testWidgets('labels days relative to today and follows the 24 hour setting', (
    tester,
  ) async {
    late BuildContext captured;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(alwaysUse24HourFormat: true),
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final now = DateTime(2026, 12, 2, 18);
    expect(
      formatChatDay(captured, DateTime(2026, 12, 2, 8), now: now),
      'Today',
    );
    expect(
      formatChatDay(captured, DateTime(2026, 12, 1, 23), now: now),
      'Yesterday',
    );
    expect(
      formatChatDay(captured, DateTime(2026, 11, 20), now: now),
      'Fri, Nov 20',
    );
    expect(formatChatTime(captured, DateTime(2026, 12, 2, 18, 5)), '18:05');
  });

  testWidgets('only the last bubble in a group shows its time', (tester) async {
    final start = DateTime.now();
    final older = _message('7', start);
    final newer = _message('7', start.add(const Duration(seconds: 30)));
    Widget bubble(
      ChatMessage message, {
      required bool first,
      required bool last,
    }) => ChatMessageBubble(
      message: message,
      isOutgoing: true,
      animate: false,
      isFirstInGroup: first,
      isLastInGroup: last,
      onLoadImage: (_) async => Uint8List(0),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: Column(
            children: [
              bubble(older, first: true, last: false),
              bubble(newer, first: false, last: true),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Hello'), findsNWidgets(2));
    expect(find.byType(AppChatDeliveryIndicator), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
