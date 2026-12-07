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

  testWidgets('a failed picture offers retry from its label', (tester) async {
    var retries = 0;
    final picture = ChatMessage(
      id: 'pending-image:1',
      imageKey: 'pending-image:1',
      text: '',
      senderId: '7',
      isFromPeer: false,
      createdAt: DateTime.now(),
      deliveryStatus: ChatMessageDeliveryStatus.failed,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: ChatMessageBubble(
            message: picture,
            isOutgoing: true,
            animate: false,
            onLoadImage: (_) => Uint8List.fromList(_onePixelPng),
            onRetry: () => retries++,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Not sent. Tap to retry.'));
    expect(retries, 1);
    expect(tester.takeException(), isNull);
  });
}

const _onePixelPng = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
  0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00,
  0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];
