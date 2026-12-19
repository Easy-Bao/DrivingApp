import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/domain/entities/lost_item_request.dart';
import 'package:driver/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:driver/src/features/notifications/presentation/pages/notifications_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements NotificationsRepository {
  _MockRepository() {
    when(fetchLostItems).thenAnswer((_) async => const Ok([]));
  }
}

const _approved = DriverNotification(
  id: 4,
  title: 'Document approved',
  body: 'Your driver license was approved.',
  isRead: false,
);

void main() {
  late _MockRepository repository;

  setUp(() {
    repository = _MockRepository();
    when(() => repository.fetchPage()).thenAnswer(
      (_) async => const Ok(
        OffsetPage(items: [_approved], hasMore: false, nextOffset: null),
      ),
    );
  });

  test('loads the inbox and saves a read', () async {
    when(() => repository.markRead(4)).thenAnswer((_) async => const Ok(null));
    final cubit = NotificationsCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.items.single.isRead, isFalse);
    await cubit.markRead(4);
    await cubit.markRead(4);

    expect(cubit.state.items.single.isRead, isTrue);
    verify(() => repository.markRead(4)).called(1);
  });

  test('shows a notification unread again when saving fails', () async {
    when(() => repository.markRead(4))
        .thenAnswer((_) async => const Err(NetworkFailure('offline')));
    final cubit = NotificationsCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.markRead(4);

    expect(cubit.state.items.single.isRead, isFalse);
  });

  test('mark all read restores the list when it fails', () async {
    when(() => repository.markAllRead())
        .thenAnswer((_) async => const Err(NetworkFailure('offline')));
    final cubit = NotificationsCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.markAllRead();

    expect(cubit.state.items.single.isRead, isFalse);
    expect(cubit.state.errorMessage, isNotNull);
  });

  test('time labels stay short', () {
    final now = DateTime(2026, 12, 3, 15);
    expect(notificationTimeLabel(now, now), 'Just now');
    expect(
      notificationTimeLabel(now.subtract(const Duration(minutes: 5)), now),
      '5 min ago',
    );
    expect(
      notificationTimeLabel(now.subtract(const Duration(hours: 2)), now),
      '2 h ago',
    );
    expect(notificationTimeLabel(DateTime(2026, 11, 28), now), 'Nov 28');
    expect(notificationTimeLabel(DateTime(2025, 1, 2), now), 'Jan 2, 2025');
    expect(notificationTimeLabel(null, now), '');
  });

  test('an answered lost item leaves the list; a failed one stays', () async {
    const request = LostItemRequest(id: 7, description: 'Black umbrella');
    when(repository.fetchLostItems)
        .thenAnswer((_) async => const Ok([request]));
    when(
      () => repository.answerLostItem(reportId: 7, found: true, note: 'Desk'),
    ).thenAnswer((_) async => const Err(NetworkFailure('offline')));
    final cubit = NotificationsCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.lostItems, [request]);

    final error = await cubit.answerLostItem(7, found: true, note: 'Desk');
    expect(error, isNotNull);
    expect(cubit.state.lostItems, [request]);
    expect(cubit.state.answeringLostItemId, isNull);

    when(
      () => repository.answerLostItem(reportId: 7, found: true, note: 'Desk'),
    ).thenAnswer((_) async => const Ok(null));
    expect(await cubit.answerLostItem(7, found: true, note: 'Desk'), isNull);
    expect(cubit.state.lostItems, isEmpty);
  });
}
