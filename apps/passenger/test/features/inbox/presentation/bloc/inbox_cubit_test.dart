import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/inbox/domain/entities/inbox_notification.dart';
import 'package:passenger/src/features/inbox/domain/repositories/inbox_repository.dart';
import 'package:passenger/src/features/inbox/presentation/bloc/inbox_cubit.dart';
import 'package:passenger/src/features/inbox/presentation/bloc/inbox_state.dart';

class MockInboxRepository extends Mock implements InboxRepository {}

class MockPaginatedInboxRepository extends Mock
    implements InboxRepository, PaginatedInboxRepository {}

class MockReadableInboxRepository extends Mock
    implements
        InboxRepository,
        PaginatedInboxRepository,
        ReadableInboxRepository {}

class MockDismissibleInboxRepository extends Mock
    implements
        InboxRepository,
        PaginatedInboxRepository,
        DismissibleInboxRepository {}

void main() {
  final notification = InboxNotification(
    id: 'private-notification',
    title: 'Driver assigned',
    message: 'Private ride details',
    timestamp: DateTime(2026, 8, 7),
    type: 'ride',
    isRead: false,
  );

  test('a failed refresh keeps the list and shows the reason', () async {
    final repository = MockInboxRepository();
    var isOffline = false;
    when(() => repository.fetchPassengerNotifications('p')).thenAnswer(
      (_) async => isOffline
          ? const Err(NetworkFailure('No connection'))
          : Ok([notification]),
    );
    final cubit = InboxCubit(inboxRepository: repository);
    addTearDown(cubit.close);
    await cubit.loadNotifications('p');

    isOffline = true;
    await cubit.loadNotifications('p');
    final failed = cubit.state as InboxLoadedState;
    expect(failed.notifications, [notification]);
    expect(failed.refreshError, isNotEmpty);

    isOffline = false;
    await cubit.loadNotifications('p');
    expect((cubit.state as InboxLoadedState).refreshError, isNull);
  });

  test(
    'bulk read preserves arrivals and prevents duplicate requests',
    () async {
      final repository = MockInboxRepository();
      final response = Completer<Result<void, Failure>>();
      when(() => repository.fetchPassengerNotifications('p'))
          .thenAnswer((_) async => Ok([notification]));
      when(() => repository.markAllPassengerNotificationsAsRead('p'))
          .thenAnswer((_) => response.future);
      final cubit = InboxCubit(inboxRepository: repository);
      addTearDown(cubit.close);
      await cubit.loadNotifications('p');
      final pending = cubit.markAllNotificationsAsRead();
      expect((cubit.state as InboxLoadedState).isMarkingAllRead, isTrue);
      await cubit.markAllNotificationsAsRead();
      cubit.addLocalNotification(notification.copyWith(id: 'new'));
      response.complete(const Ok(null));
      await pending;
      final state = cubit.state as InboxLoadedState;
      expect(state.isMarkingAllRead, isFalse);
      expect(
        state.notifications.singleWhere((n) => n.id == notification.id).isRead,
        isTrue,
      );
      expect(
        state.notifications.singleWhere((n) => n.id == 'new').isRead,
        isFalse,
      );
      verify(() => repository.markAllPassengerNotificationsAsRead('p'))
          .called(1);
      await cubit.loadNotifications('p');
      expect(
        (cubit.state as InboxLoadedState).notifications
            .singleWhere((n) => n.id == notification.id)
            .isRead,
        isTrue,
      );
    },
  );

  test('bulk read failure keeps unread items and permits retry', () async {
    final repository = MockInboxRepository();
    when(() => repository.fetchPassengerNotifications('p'))
        .thenAnswer((_) async => Ok([notification]));
    when(() => repository.markAllPassengerNotificationsAsRead('p'))
        .thenAnswer((_) async => const Err(NetworkFailure('Offline')));
    final cubit = InboxCubit(inboxRepository: repository);
    addTearDown(cubit.close);
    await cubit.loadNotifications('p');
    await cubit.markAllNotificationsAsRead();
    final failed = cubit.state as InboxLoadedState;
    expect(failed.notifications.single.isRead, isFalse);
    expect(failed.markAllReadError, isNotNull);
    expect(failed.isMarkingAllRead, isFalse);
    when(() => repository.markAllPassengerNotificationsAsRead('p'))
        .thenAnswer((_) async => const Ok(null));
    await cubit.markAllNotificationsAsRead();
    expect(
      (cubit.state as InboxLoadedState).notifications.single.isRead,
      isTrue,
    );
    expect((cubit.state as InboxLoadedState).markAllReadError, isNull);
  });

  test('bulk read result cannot cross an account change', () async {
    final repository = MockInboxRepository();
    final response = Completer<Result<void, Failure>>();
    when(() => repository.fetchPassengerNotifications(any()))
        .thenAnswer((_) async => Ok([notification]));
    when(() => repository.markAllPassengerNotificationsAsRead('first'))
        .thenAnswer((_) => response.future);
    final cubit = InboxCubit(inboxRepository: repository);
    addTearDown(cubit.close);
    await cubit.loadNotifications('first');
    final pending = cubit.markAllNotificationsAsRead();
    cubit.clearSessionData();
    await cubit.loadNotifications('second');
    response.complete(const Ok(null));
    await pending;
    expect(
      (cubit.state as InboxLoadedState).notifications.single.isRead,
      isFalse,
    );
    expect((cubit.state as InboxLoadedState).isMarkingAllRead, isFalse);
  });

  test('clears passenger-scoped notifications when the session ends', () async {
    final cubit = InboxCubit(inboxRepository: MockInboxRepository());
    cubit.addLocalNotification(notification);

    expect(cubit.state, isA<InboxLoadedState>());

    cubit.clearSessionData();

    expect(cubit.state, const InboxInitialState());
    await cubit.close();
  });

  test(
    'discards a notification response that completes after logout',
    () async {
      final repository = MockInboxRepository();
      final response = Completer<Result<List<InboxNotification>, Failure>>();
      when(() => repository.fetchPassengerNotifications('passenger-1'))
          .thenAnswer((_) => response.future);
      final cubit = InboxCubit(inboxRepository: repository);

      final pendingLoad = cubit.loadNotifications('passenger-1');
      expect(cubit.state, const InboxLoadingState());

      cubit.clearSessionData();
      response.complete(Ok([notification]));
      await pendingLoad;

      expect(cubit.state, const InboxInitialState());
      await cubit.close();
    },
  );

  test('coalesces concurrent loads for the same passenger', () async {
    final repository = MockInboxRepository();
    final response = Completer<Result<List<InboxNotification>, Failure>>();
    when(() => repository.fetchPassengerNotifications('passenger-1'))
        .thenAnswer((_) => response.future);
    final cubit = InboxCubit(inboxRepository: repository);

    final firstLoad = cubit.loadNotifications('passenger-1');
    final secondLoad = cubit.loadNotifications('passenger-1');
    response.complete(Ok([notification]));
    await Future.wait([firstLoad, secondLoad]);

    verify(() => repository.fetchPassengerNotifications('passenger-1'))
        .called(1);
    await cubit.close();
  });

  test('appends a paginated notification page', () async {
    final repository = MockPaginatedInboxRepository();
    when(
      () => repository.fetchPassengerNotificationsPage(
        'passenger-1',
        limit: 50,
        offset: 0,
      ),
    ).thenAnswer(
      (_) async =>
          Ok(OffsetPage(items: [notification], hasMore: true, nextOffset: 50)),
    );
    final older = notification.copyWith(isRead: true);
    when(
      () => repository.fetchPassengerNotificationsPage(
        'passenger-1',
        limit: 50,
        offset: 50,
      ),
    ).thenAnswer(
      (_) async =>
          Ok(OffsetPage(items: [older], hasMore: false, nextOffset: null)),
    );
    final cubit = InboxCubit(inboxRepository: repository);

    await cubit.loadNotifications('passenger-1');
    await cubit.loadMoreNotifications();

    final state = cubit.state as InboxLoadedState;
    expect(state.notifications, hasLength(1), reason: 'duplicate ids merge');
    expect(state.hasMore, isFalse);
    await cubit.close();
  });

  test(
    'retains a notification after its legacy expiry timestamp passes',
    () async {
      final repository = MockInboxRepository();
      final legacyNotification = InboxNotification.fromJson(const {
        'id': 'legacy-notification',
        'title': 'Ride update',
        'body': 'Your ride is still available in history.',
        'type': 'ride',
        'is_read': true,
        'created_at': '2026-01-01T00:00:00Z',
        'expires_at': '2026-01-02T00:00:00Z',
      });
      when(() => repository.fetchPassengerNotifications('passenger-1'))
          .thenAnswer((_) async => Ok([legacyNotification]));
      final cubit = InboxCubit(inboxRepository: repository);

      await cubit.loadNotifications('passenger-1');

      final state = cubit.state as InboxLoadedState;
      expect(state.notifications.single, legacyNotification);
      await cubit.close();
    },
  );

  test('persists a server notification dismissal after a swipe', () async {
    final repository = MockDismissibleInboxRepository();
    final remoteNotification = notification.copyWith(id: '7');
    when(
      () => repository.fetchPassengerNotificationsPage(
        'passenger-1',
        limit: 50,
        offset: 0,
      ),
    ).thenAnswer(
      (_) async => Ok(
        OffsetPage(
          items: [remoteNotification],
          hasMore: false,
          nextOffset: null,
        ),
      ),
    );
    when(() => repository.deletePassengerNotification('passenger-1', '7'))
        .thenAnswer((_) async => const Ok(null));
    final cubit = InboxCubit(inboxRepository: repository);

    await cubit.loadNotifications('passenger-1');
    cubit.dismissNotificationById('7');
    await Future<void>.delayed(Duration.zero);

    expect((cubit.state as InboxLoadedState).notifications, isEmpty);
    verify(() => repository.deletePassengerNotification('passenger-1', '7'))
        .called(1);
    await cubit.close();
  });

  test('marks and dismisses notifications accurately by id', () async {
    final repository = MockDismissibleInboxRepository();
    final first = notification.copyWith(id: '10', isRead: false);
    final second = notification.copyWith(
      id: '11',
      title: 'Driver message',
      type: 'chat',
      isRead: false,
      timestamp: DateTime(2026, 8, 6),
    );
    when(
      () => repository.fetchPassengerNotificationsPage(
        'passenger-1',
        limit: 50,
        offset: 0,
      ),
    ).thenAnswer(
      (_) async => Ok(
        OffsetPage(items: [first, second], hasMore: false, nextOffset: null),
      ),
    );
    when(() => repository.deletePassengerNotification('passenger-1', '11'))
        .thenAnswer((_) async => const Ok(null));
    final cubit = InboxCubit(inboxRepository: repository);
    addTearDown(cubit.close);

    await cubit.loadNotifications('passenger-1');
    cubit.markNotificationAsReadById('11');

    final afterRead = cubit.state as InboxLoadedState;
    expect(afterRead.notifications.first.isRead, isFalse);
    expect(afterRead.notifications.last.isRead, isTrue);

    cubit.dismissNotificationById('11');
    await Future<void>.delayed(Duration.zero);

    final afterDismiss = cubit.state as InboxLoadedState;
    expect(afterDismiss.notifications.map((n) => n.id).toList(), ['10']);
    verify(() => repository.deletePassengerNotification('passenger-1', '11'))
        .called(1);
  });

  test('discards stale loadMoreNotifications response when a refresh completes first', () async {
    final repository = MockPaginatedInboxRepository();
    final pageTwoCompleter =
        Completer<Result<OffsetPage<InboxNotification>, Failure>>();
    final initialItem = notification.copyWith(id: '1');
    final refreshedItem = notification.copyWith(
      id: '2',
      timestamp: DateTime(2026, 8, 8),
    );
    final stalePageTwoItem = notification.copyWith(
      id: 'stale-99',
      timestamp: DateTime(2026, 8, 1),
    );
    var pageOneCalls = 0;

    when(
      () => repository.fetchPassengerNotificationsPage(
        'passenger-1',
        limit: 50,
        offset: 0,
      ),
    ).thenAnswer((_) async {
      pageOneCalls += 1;
      if (pageOneCalls == 1) {
        return Ok(
          OffsetPage(items: [initialItem], hasMore: true, nextOffset: 50),
        );
      }
      return Ok(
        OffsetPage(items: [refreshedItem], hasMore: true, nextOffset: 50),
      );
    });
    when(
      () => repository.fetchPassengerNotificationsPage(
        'passenger-1',
        limit: 50,
        offset: 50,
      ),
    ).thenAnswer((_) => pageTwoCompleter.future);

    final cubit = InboxCubit(inboxRepository: repository);
    addTearDown(cubit.close);

    await cubit.loadNotifications('passenger-1');
    final staleLoadMore = cubit.loadMoreNotifications();
    await cubit.loadNotifications('passenger-1');

    pageTwoCompleter.complete(
      Ok(
        OffsetPage(items: [stalePageTwoItem], hasMore: false, nextOffset: null),
      ),
    );
    await staleLoadMore;

    final loaded = cubit.state as InboxLoadedState;
    expect(loaded.notifications.map((n) => n.id).toList(), ['2']);
    expect(loaded.hasMore, isTrue);
    expect(loaded.nextOffset, 50);
  });

  test('restores dismissed notification and surfaces error when server deletion fails', () async {
    final repository = MockDismissibleInboxRepository();
    final remoteNotification = notification.copyWith(id: '42');
    when(
      () => repository.fetchPassengerNotificationsPage(
        'passenger-1',
        limit: 50,
        offset: 0,
      ),
    ).thenAnswer(
      (_) async => Ok(
        OffsetPage(
          items: [remoteNotification],
          hasMore: false,
          nextOffset: null,
        ),
      ),
    );
    when(() => repository.deletePassengerNotification('passenger-1', '42'))
        .thenAnswer(
          (_) async =>
              const Err(NetworkFailure('Unable to delete notification')),
        );

    final cubit = InboxCubit(inboxRepository: repository);
    addTearDown(cubit.close);

    await cubit.loadNotifications('passenger-1');
    cubit.dismissNotificationById('42');
    expect((cubit.state as InboxLoadedState).notifications, isEmpty);

    await Future<void>.delayed(Duration.zero);

    final restored = cubit.state as InboxLoadedState;
    expect(restored.notifications.map((n) => n.id).toList(), ['42']);
    expect(restored.dismissError, isNotNull);

    cubit.clearDismissError();
    expect((cubit.state as InboxLoadedState).dismissError, isNull);
  });

  test(
    'supports deferred dismissal with undo before the undo window expires',
    () async {
      final repository = MockDismissibleInboxRepository();
      final remoteNotification = notification.copyWith(id: '55');
      when(
        () => repository.fetchPassengerNotificationsPage(
          'passenger-1',
          limit: 50,
          offset: 0,
        ),
      ).thenAnswer(
        (_) async => Ok(
          OffsetPage(
            items: [remoteNotification],
            hasMore: false,
            nextOffset: null,
          ),
        ),
      );
      when(() => repository.deletePassengerNotification('passenger-1', '55'))
          .thenAnswer((_) async => const Ok(null));

      final cubit = InboxCubit(inboxRepository: repository);
      addTearDown(cubit.close);

      await cubit.loadNotifications('passenger-1');
      cubit.dismissNotificationById(
        '55',
        deferDelete: const Duration(milliseconds: 60),
      );
      expect((cubit.state as InboxLoadedState).notifications, isEmpty);
      verifyNever(
        () => repository.deletePassengerNotification('passenger-1', '55'),
      );

      expect(cubit.undoDismissNotification('55'), isTrue);
      expect((cubit.state as InboxLoadedState).notifications.map((n) => n.id), [
        '55',
      ]);

      await Future<void>.delayed(const Duration(milliseconds: 90));
      verifyNever(
        () => repository.deletePassengerNotification('passenger-1', '55'),
      );

      cubit.dismissNotificationById(
        '55',
        deferDelete: const Duration(milliseconds: 30),
      );
      await Future<void>.delayed(const Duration(milliseconds: 60));
      verify(() => repository.deletePassengerNotification('passenger-1', '55'))
          .called(1);
    },
  );

  group('single reads', () {
    late MockReadableInboxRepository repository;
    final saved = notification.copyWith(id: '10');

    setUp(() {
      repository = MockReadableInboxRepository();
      when(
        () => repository.fetchPassengerNotificationsPage(
          'passenger-1',
          limit: 50,
          offset: 0,
        ),
      ).thenAnswer(
        (_) async =>
            Ok(OffsetPage(items: [saved], hasMore: false, nextOffset: null)),
      );
    });

    test('saves the read so it survives a restart', () async {
      when(
        () => repository.markPassengerNotificationAsRead('passenger-1', '10'),
      ).thenAnswer((_) async => const Ok(null));
      final cubit = InboxCubit(inboxRepository: repository);
      addTearDown(cubit.close);
      await cubit.loadNotifications('passenger-1');

      cubit.markNotificationAsReadById('10');
      cubit.markNotificationAsReadById('10');
      await Future<void>.delayed(Duration.zero);

      expect(
        (cubit.state as InboxLoadedState).notifications.single.isRead,
        isTrue,
      );
      verify(
        () => repository.markPassengerNotificationAsRead('passenger-1', '10'),
      ).called(1);
    });

    test('shows it unread again when saving fails', () async {
      when(
        () => repository.markPassengerNotificationAsRead('passenger-1', '10'),
      ).thenAnswer((_) async => const Err(NetworkFailure('offline')));
      final cubit = InboxCubit(inboxRepository: repository);
      addTearDown(cubit.close);
      await cubit.loadNotifications('passenger-1');

      cubit.markNotificationAsReadById('10');
      await Future<void>.delayed(Duration.zero);

      expect(
        (cubit.state as InboxLoadedState).notifications.single.isRead,
        isFalse,
      );
    });

    test('keeps device-only alerts local', () async {
      final cubit = InboxCubit(inboxRepository: repository);
      addTearDown(cubit.close);
      await cubit.loadNotifications('passenger-1');
      cubit.addLocalNotification(notification.copyWith(id: 'chat-event-uuid'));

      cubit.markNotificationAsReadById('chat-event-uuid');
      await Future<void>.delayed(Duration.zero);

      verifyNever(
        () => repository.markPassengerNotificationAsRead(any(), any()),
      );
    });
  });

  test('marks all read when unread items may sit on later pages', () async {
    final repository = MockPaginatedInboxRepository();
    when(
      () => repository.fetchPassengerNotificationsPage(
        'passenger-1',
        limit: 50,
        offset: 0,
      ),
    ).thenAnswer(
      (_) async => Ok(
        OffsetPage(
          items: [notification.copyWith(id: '10', isRead: true)],
          hasMore: true,
          nextOffset: 50,
        ),
      ),
    );
    when(() => repository.markAllPassengerNotificationsAsRead('passenger-1'))
        .thenAnswer((_) async => const Ok(null));
    final cubit = InboxCubit(inboxRepository: repository);
    addTearDown(cubit.close);
    await cubit.loadNotifications('passenger-1');

    await cubit.markAllNotificationsAsRead();

    verify(() => repository.markAllPassengerNotificationsAsRead('passenger-1'))
        .called(1);
  });
}
