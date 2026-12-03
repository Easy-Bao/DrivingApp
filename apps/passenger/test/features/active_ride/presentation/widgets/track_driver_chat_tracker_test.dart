import 'package:chat/chat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/track_driver_chat_tracker.dart';

class _Session extends Mock implements SessionStore {}

class _ChatFactory extends Mock implements ChatRepositoryFactory {}

class _ChatRepository extends Mock implements ChatRepository {}

void main() {
  late _Session session;
  late _ChatRepository chat;
  late TrackDriverChatTracker tracker;
  var fetches = 0;

  setUp(() async {
    session = _Session();
    chat = _ChatRepository();
    final factory = _ChatFactory();
    fetches = 0;
    when(() => session.readPassengerId()).thenAnswer((_) async => '7');
    when(() => session.readChatReadAt('ride-1')).thenAnswer((_) async => null);
    when(() => factory.create(currentUserId: any(named: 'currentUserId')))
        .thenReturn(chat);
    when(() => chat.dispose()).thenAnswer((_) async {});
    when(() => chat.fetchRoomMessages('ride-1')).thenAnswer((_) async {
      fetches++;
      return Ok([
        ChatMessage(
          text: 'At the gate',
          senderId: '9',
          isFromPeer: true,
          createdAt: DateTime.utc(2026),
        ),
      ]);
    });
    tracker = TrackDriverChatTracker(
      rideId: 'ride-1',
      chatRepositoryFactory: factory,
      sessionService: session,
      lifecycleCoordinator: AppLifecycleCoordinator(),
    )..start();
    await pumpEventQueue();
  });

  tearDown(() => tracker.dispose());

  test('refreshes when a message arrives for this ride only', () async {
    tracker.setRealtimeConnected(true);
    final before = fetches;

    tracker.onChatMessage('ride-2');
    await pumpEventQueue();
    expect(fetches, before);

    tracker.onChatMessage('ride-1');
    await pumpEventQueue();
    expect(fetches, before + 1);
    expect(tracker.unreadCount.value, 1);
  });
}
