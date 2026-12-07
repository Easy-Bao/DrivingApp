import 'package:chat/chat.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/active_ride/presentation/controllers/driver_trip_chat_tracker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class _Session extends Mock implements SessionStore {}

class _Factory extends Mock implements ChatRepositoryFactory {}

class _Repository extends Mock implements ChatRepository {}

void main() {
  test('reopening a trip counts only unread passenger messages', () async {
    final session = _Session();
    final factory = _Factory();
    final lifecycle = AppLifecycleCoordinator();
    addTearDown(lifecycle.dispose);
    when(() => session.readDriverId()).thenAnswer((_) async => 'driver');

    ChatMessage message(String sender, ChatMessageDeliveryStatus status) =>
        ChatMessage(
          text: 'Here',
          senderId: sender,
          isFromPeer: sender != 'driver',
          createdAt: DateTime.utc(2026),
          deliveryStatus: status,
        );

    final repositories = [_Repository(), _Repository()].iterator;
    DriverTripChatTracker openTrip(List<ChatMessage> history) {
      repositories.moveNext();
      final repository = repositories.current;
      final unread = history.where(
        (message) =>
            message.isFromPeer &&
            message.deliveryStatus != ChatMessageDeliveryStatus.seen,
      );
      when(() => repository.fetchUnreadSummary('ride'))
          .thenAnswer((_) async => Ok(ChatUnreadSummary(count: unread.length)));
      when(repository.dispose).thenAnswer((_) async {});
      when(() => factory.create(currentUserId: 'driver'))
          .thenReturn(repository);
      final tracker = DriverTripChatTracker(
        chatRepositoryFactory: factory,
        sessionService: session,
        lifecycleCoordinator: lifecycle,
      );
      addTearDown(tracker.dispose);
      return tracker;
    }

    final initial = openTrip([
      message('passenger', ChatMessageDeliveryStatus.sent),
    ]);
    await initial.initialize();
    await initial.refreshUnreadCount('ride');
    expect(initial.unreadCount.value, 1);

    final reopened = openTrip([
      message('passenger', ChatMessageDeliveryStatus.seen),
      message('driver', ChatMessageDeliveryStatus.sent),
      message('passenger', ChatMessageDeliveryStatus.sent),
    ]);
    await reopened.initialize();
    await reopened.refreshUnreadCount('ride');
    expect(reopened.unreadCount.value, 1);
  });
}
