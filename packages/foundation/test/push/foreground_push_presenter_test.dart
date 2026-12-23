import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Color;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

class _Messaging implements PushMessaging {
  final foreground = StreamController<ForegroundPush>.broadcast();

  Future<void> close() => foreground.close();

  @override
  Stream<ForegroundPush> get foregroundMessages => foreground.stream;

  @override
  Future<Map<String, String>?> initialOpenedData() async => null;

  @override
  Stream<Map<String, String>> get openedData => const Stream.empty();

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<String?> token() async => 'token';

  @override
  Stream<String> get tokenRefreshes => const Stream.empty();
}

class _Notifications implements LocalNotifications {
  final shown = <ForegroundPush>[];
  void Function(String? payload)? tap;
  int initializations = 0;

  @override
  Future<void> initialize(void Function(String? payload) onTap) async {
    initializations++;
    tap = onTap;
  }

  @override
  Future<void> show(ForegroundPush push) async => shown.add(push);

  final cleared = <String>[];

  @override
  Future<void> clear(String tag) async => cleared.add(tag);
}

void main() {
  late _Messaging messaging;
  late _Notifications notifications;
  late ForegroundPushPresenter presenter;

  setUp(() {
    messaging = _Messaging();
    notifications = _Notifications();
    presenter = ForegroundPushPresenter(
      messaging: messaging,
      notifications: notifications,
    );
  });

  tearDown(() async {
    await presenter.stop();
    await messaging.close();
  });

  test('shows pushes that arrive while the app is open', () async {
    await presenter.start(onOpened: (_) {});

    messaging.foreground.add(
      const ForegroundPush(
        title: 'Driver found',
        body: 'Juan is on the way',
        channelId: 'rides',
        tag: 'ride-7',
        data: {'type': 'ride_update', 'ride_id': '7'},
      ),
    );
    await pumpEventQueue();

    expect(notifications.shown.single.title, 'Driver found');
    expect(notifications.shown.single.tag, 'ride-7');
  });

  test('skips pushes the app asks to hide and empty pushes', () async {
    await presenter.start(
      onOpened: (_) {},
      shouldShow: (data) => data['room_id'] != 'room-7',
    );

    messaging.foreground
      ..add(
        const ForegroundPush(
          title: 'Ana',
          body: 'Hello',
          data: {'type': 'chat', 'room_id': 'room-7'},
        ),
      )
      ..add(const ForegroundPush(title: '', body: ''));
    await pumpEventQueue();

    expect(notifications.shown, isEmpty);
  });

  test('routes a tapped notification and sets up only once', () async {
    final opened = <Map<String, String>>[];
    await presenter.start(onOpened: opened.add);
    await presenter.start(onOpened: opened.add);

    notifications.tap?.call(jsonEncode({'type': 'inbox'}));
    notifications.tap?.call('not json');

    expect(notifications.initializations, 1);
    expect(opened, [
      {'type': 'inbox'},
    ]);
  });

  test('clears a notification by its tag', () async {
    await presenter.clear('chat-7');

    expect(notifications.cleared, ['chat-7']);
  });

  group('PluginLocalNotifications', () {
    const push = ForegroundPush(
      title: 'Ana',
      body: 'I am at the gate near the pharmacy, beside the blue tricycle.',
      channelId: 'messages',
      tag: 'chat-room',
    );

    test('uses the app icon, accent and the full message when expanded', () {
      final details = PluginLocalNotifications(
        androidIcon: '@drawable/ic_notification',
        accentColor: const Color(0xFFF59E0B),
      ).androidDetails(push);

      expect(details.icon, '@drawable/ic_notification');
      expect(details.color, const Color(0xFFF59E0B));
      expect(details.channelId, 'messages');
      expect(details.importance, Importance.high);
      expect(details.category, AndroidNotificationCategory.message);
      final style = details.styleInformation;
      expect(style, isA<BigTextStyleInformation>());
      expect((style! as BigTextStyleInformation).bigText, push.body);
    });

    test('a tagged push replaces the one the system already shows', () {
      expect(PluginLocalNotifications.notificationId(push), 0);
      expect(
        PluginLocalNotifications.notificationId(
          const ForegroundPush(title: 'Credits', body: 'Top up approved.'),
        ),
        isNot(0),
      );
    });

    test('falls back to the general channel without a category', () {
      final details = PluginLocalNotifications().androidDetails(
        const ForegroundPush(title: 'Credits', body: 'Top up approved.'),
      );

      expect(details.channelId, 'general');
      expect(details.icon, '@mipmap/ic_launcher');
      expect(details.importance, Importance.defaultImportance);
      expect(details.category, isNull);
    });
  });
}
