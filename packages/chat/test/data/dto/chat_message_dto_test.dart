import 'package:chat/chat.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('server echo is sent and only an explicit receipt is seen', () {
    const payload = <String, dynamic>{
      'id': 'picture-1',
      'text': '',
      'sender_id': '7',
      'created_at': '2026-10-23T00:00:00Z',
      'image_key': 'private-picture',
    };
    final sent = ChatMessageDto.fromJson(payload).toEntity(currentUserId: '7');
    expect(sent.deliveryStatus, ChatMessageDeliveryStatus.sent);
    expect(sent.hasImage, isTrue);
    final seen = ChatMessageDto.fromJson(const {...payload, 'seen': true})
        .toEntity(currentUserId: '7');
    expect(seen.deliveryStatus, ChatMessageDeliveryStatus.seen);
  });

  test('reads the sender label echoed with a message', () {
    final message = ChatMessageDto.fromJson(const {
      'id': 'server-1',
      'client_message_id': 'c-1',
      'text': 'Ok',
      'sender_id': '7',
      'created_at': '2026-10-23T00:00:00Z',
    }).toEntity(currentUserId: '7');

    expect(message.clientMessageId, 'c-1');
  });

  test('destructures canonical and legacy chat fields', () {
    final message = ChatMessageDto.fromJson(const {
      'message_id': 303,
      'message': 'Passenger is ready',
      'sender_id': 42,
      'created_at': '2026-09-04T08:00:00Z',
      'delivery_status': 'sent',
    });

    expect(message.id, startsWith('legacy:42:'));
    expect(message.text, 'Passenger is ready');
    expect(message.senderId, '42');
    expect(message.createdAt, DateTime.utc(2026, 9, 4, 8));
    expect(message.deliveryStatus, ChatMessageDeliveryStatus.sent);
  });

  test('rejects non-string message fields at the transport boundary', () {
    expect(
      () => ChatMessageDto.fromJson(const {'text': 42}),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => ChatMessageDto.fromJson(const {'createdAt': 42}),
      throwsA(isA<FormatException>()),
    );
  });

  test('a picture message is recognised from the fetch path or flag', () {
    final withPath = ChatMessageDto.fromJson(const {
      'id': 'picture-2',
      'text': '',
      'sender_id': '7',
      'created_at': '2026-10-23T00:00:00Z',
      'has_image': true,
      'image_url': '/api/v1/chat/rooms/ride-1/messages/picture-2/image',
    }).toEntity(currentUserId: '7');
    final withFlagOnly = ChatMessageDto.fromJson(const {
      'id': 'picture-3',
      'text': '',
      'sender_id': '7',
      'created_at': '2026-10-23T00:00:00Z',
      'has_image': true,
    }).toEntity(currentUserId: '7');
    final textOnly = ChatMessageDto.fromJson(const {
      'id': 'text-1',
      'text': 'Hello',
      'sender_id': '7',
      'created_at': '2026-10-23T00:00:00Z',
      'has_image': false,
    }).toEntity(currentUserId: '7');

    expect(withPath.hasImage, isTrue);
    expect(withFlagOnly.hasImage, isTrue);
    expect(textOnly.hasImage, isFalse);
  });
}
