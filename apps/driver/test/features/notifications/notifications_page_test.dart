import 'package:design_system/design_system.dart';
import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_state.dart';
import 'package:driver/src/features/notifications/presentation/pages/notifications_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements NotificationsRepository {}

void main() {
  Future<NotificationsCubit> show(
    WidgetTester tester,
    List<DriverNotification> items,
  ) async {
    final repository = _MockRepository();
    when(() => repository.fetchPage()).thenAnswer(
      (_) async =>
          Ok(OffsetPage(items: items, hasMore: false, nextOffset: null)),
    );
    when(() => repository.markRead(any()))
        .thenAnswer((_) async => const Ok(null));
    final cubit = NotificationsCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: NotificationsPage(now: () => DateTime(2026, 12, 3, 15)),
        ),
      ),
    );
    return cubit;
  }

  testWidgets('says when there are no notifications', (tester) async {
    await show(tester, const []);

    expect(find.text('No notifications yet.'), findsOneWidget);
    expect(find.text('Mark all read'), findsNothing);
  });

  testWidgets('opening a notification marks it read', (tester) async {
    final cubit = await show(tester, [
      DriverNotification(
        id: 4,
        title: 'Document approved',
        body: 'Your driver license was approved.',
        isRead: false,
        createdAt: DateTime(2026, 12, 3, 14, 55),
      ),
    ]);

    expect(find.text('5 min ago'), findsOneWidget);
    expect(find.text('Mark all read'), findsOneWidget);
    await tester.tap(find.text('Document approved'));
    await tester.pump();

    expect(cubit.state.items.single.isRead, isTrue);
    expect(find.text('Mark all read'), findsNothing);
  });

  testWidgets('shows skeleton placeholders while notifications load', (
    tester,
  ) async {
    final cubit = NotificationsCubit(repository: _MockRepository())
      ..emit(const NotificationsState(isLoading: true));
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: const NotificationsPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(
      find.byKey(
        const ValueKey<String>('driver-notifications-loading-skeleton'),
      ),
      findsOneWidget,
    );
  });
}
