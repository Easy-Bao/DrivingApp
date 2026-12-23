import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/inbox/data/datasources/inbox_remote_data_source.dart';
import 'package:passenger/src/features/inbox/data/repositories/inbox_repository_impl.dart';
import 'package:passenger/src/features/inbox/domain/entities/inbox_notification.dart';

class MockInboxRemoteDataSource extends Mock implements InboxRemoteDataSource {}

void main() {
  test('bulk read maps success and network failures', () async {
    final source = MockInboxRemoteDataSource();
    final repository = InboxRepositoryImpl(remoteDataSource: source);
    when(() => source.markAllNotificationsAsRead('p')).thenAnswer((_) async {});
    expect(
      (await repository.markAllPassengerNotificationsAsRead('p')).isOk,
      isTrue,
    );
    when(() => source.markAllNotificationsAsRead('p'))
        .thenThrow(const SocketException('offline'));
    final result = await repository.markAllPassengerNotificationsAsRead('p');
    result.fold(
      (failure) => expect(failure, isA<NetworkFailure>()),
      (_) => fail('expected failure'),
    );
  });

  test(
    'fetchPassengerNotificationsPage preserves chat deep-link fields',
    () async {
      final remoteDataSource = MockInboxRemoteDataSource();
      final repository = InboxRepositoryImpl(
        remoteDataSource: remoteDataSource,
      );

      when(
        () => remoteDataSource.fetchNotifications(
          'passenger-1',
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
        ),
      ).thenAnswer(
        (_) async => const OffsetPage<Map<String, dynamic>>(
          items: [
            {
              'id': 'notif-1',
              'title': 'New Chat Message',
              'message': 'Driver is here',
              'timestamp': '2026-01-01T12:00:00Z',
              'type': 'chat',
              'is_read': false,
              'room_id': 'room-123',
              'peer_id': 'driver-456',
              'peer_name': 'Driver Dave',
              'user_id': 'passenger-1',
            },
          ],
          hasMore: false,
          nextOffset: null,
        ),
      );

      final result = await repository.fetchPassengerNotificationsPage(
        'passenger-1',
      );
      late final OffsetPage<InboxNotification> page;
      result.fold(
        (failure) => fail('expected Ok, got: $failure'),
        (value) => page = value,
      );
      expect(page.items.length, 1);
      final notification = page.items.first;
      expect(notification.id, 'notif-1');
      expect(notification.roomId, 'room-123');
      expect(notification.peerId, 'driver-456');
      expect(notification.peerName, 'Driver Dave');
      expect(notification.userId, 'passenger-1');
    },
  );

  test(
    'fetchPassengerNotificationsPage maps SocketException to NetworkFailure',
    () async {
      final remoteDataSource = MockInboxRemoteDataSource();
      final repository = InboxRepositoryImpl(
        remoteDataSource: remoteDataSource,
      );

      when(
        () => remoteDataSource.fetchNotifications(
          'passenger-1',
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
        ),
      ).thenThrow(const SocketException('connection refused'));

      final result = await repository.fetchPassengerNotificationsPage(
        'passenger-1',
      );
      expect(result.isErr, isTrue);
      result.fold(
        (failure) => expect(failure, isA<NetworkFailure>()),
        (value) => fail('expected Err, got: $value'),
      );
    },
  );

  test('announcements are shown in the inbox', () async {
    final source = MockInboxRemoteDataSource();
    final repository = InboxRepositoryImpl(remoteDataSource: source);
    when(() => source.fetchNotifications('p', limit: 50, offset: 0)).thenAnswer(
      (_) async => const OffsetPage<Map<String, dynamic>>(
        items: [
          {
            'id': 1,
            'type': 'announcement',
            'title': 'Holiday hours',
            'timestamp': '2026-01-02T00:00:00Z',
          },
        ],
        hasMore: false,
        nextOffset: null,
      ),
    );

    final result = await repository.fetchPassengerNotificationsPage('p');

    final page = result.fold((_) => fail('expected a page'), (page) => page);
    expect(page.items.single.title, 'Holiday hours');
  });

  test('reads past pages that hold only hidden kinds', () async {
    final source = MockInboxRemoteDataSource();
    final repository = InboxRepositoryImpl(remoteDataSource: source);
    when(() => source.fetchNotifications('p', limit: 50, offset: 0)).thenAnswer(
      (_) async => const OffsetPage<Map<String, dynamic>>(
        items: [
          {'id': 1, 'type': 'promo', 'timestamp': '2026-01-02T00:00:00Z'},
        ],
        hasMore: true,
        nextOffset: 50,
      ),
    );
    when(() => source.fetchNotifications('p', limit: 50, offset: 50))
        .thenAnswer(
          (_) async => const OffsetPage<Map<String, dynamic>>(
            items: [
              {'id': 2, 'type': 'ride', 'timestamp': '2026-01-01T00:00:00Z'},
            ],
            hasMore: true,
            nextOffset: 100,
          ),
        );

    final result = await repository.fetchPassengerNotificationsPage('p');

    final page = result.fold((_) => fail('expected a page'), (page) => page);
    expect(page.items.map((item) => item.type), ['ride']);
    expect(page.nextOffset, 100);
    expect(page.hasMore, isTrue);
  });
}
