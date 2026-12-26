import 'package:design_system/design_system.dart';
import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/domain/entities/lost_item_request.dart';
import 'package:driver/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_state.dart';
import 'package:driver/src/features/notifications/presentation/pages/notifications_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

class _MockRepository extends Mock implements NotificationsRepository {
  _MockRepository() {
    when(fetchLostItems).thenAnswer((_) async => const Ok([]));
  }
}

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

    expect(find.text('No notifications yet'), findsOneWidget);
    expect(
      find.text('Document reviews and account updates will show up here.'),
      findsOneWidget,
    );
    expect(find.text('Mark all read'), findsNothing);
  });

  testWidgets('shows the offline picture when nothing could load', (
    tester,
  ) async {
    final repository = _MockRepository();
    when(() => repository.fetchPage()).thenAnswer(
      (_) async => const Err(
        NetworkFailure.offline('Check your internet and try again.'),
      ),
    );
    final cubit = NotificationsCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AppNetworkStatusScope(
          isUnavailable: true,
          child: BlocProvider.value(
            value: cubit,
            child: const NotificationsPage(),
          ),
        ),
      ),
    );

    expect(
      tester
          .widget<AppIllustrationPicture>(find.byType(AppIllustrationPicture))
          .illustration,
      AppIllustration.offline,
    );
    expect(find.text('No internet connection'), findsOneWidget);
    expect(find.text('Check your internet and try again.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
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
    expect(find.text('1 unread'), findsOneWidget);
    expect(find.text('Mark all read'), findsOneWidget);
    await tester.tap(find.text('Document approved'));
    await tester.pump();

    expect(cubit.state.items.single.isRead, isTrue);
    expect(find.text('Mark all read'), findsNothing);
    expect(find.text('1 unread'), findsNothing);
  });

  testWidgets('shows the announcement picture on announcements only', (
    tester,
  ) async {
    await show(tester, [
      DriverNotification(
        id: 6,
        title: 'New service area',
        body: 'Rides are open in more places.',
        type: 'announcement',
        isRead: false,
        createdAt: DateTime(2026, 12, 3, 14),
      ),
      DriverNotification(
        id: 5,
        title: 'Document approved',
        body: 'Your face photo was approved.',
        type: 'document',
        isRead: false,
        createdAt: DateTime(2026, 12, 3, 9),
      ),
    ]);

    expect(
      tester
          .widget<AppIllustrationPicture>(find.byType(AppIllustrationPicture))
          .illustration,
      AppIllustration.announcement,
    );
  });

  testWidgets(
    'shows custom SVG icons for approved and rejected document notices and approved top ups',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await show(tester, [
        DriverNotification(
          id: 10,
          title: 'Document approved',
          body: 'Your vehicle photo was approved.',
          type: 'document',
          isRead: false,
          createdAt: DateTime(2026, 12, 3, 14),
        ),
        DriverNotification(
          id: 11,
          title: 'Top up approved',
          body: '50 credits were added for top up TU-AEPM3ZQS.',
          type: 'credit_top_up',
          isRead: true,
          createdAt: DateTime(2026, 12, 3, 13),
        ),
        DriverNotification(
          id: 12,
          title: 'Document rejected',
          body: 'Upload clearer vehicle papers.',
          type: 'document',
          isRead: true,
          createdAt: DateTime(2026, 12, 3, 12),
        ),
        DriverNotification(
          id: 13,
          title: 'Document needs attention',
          body: 'Your license was not approved.',
          type: 'document',
          isRead: false,
          createdAt: DateTime(2026, 12, 3, 11, 30),
        ),
        DriverNotification(
          id: 14,
          title: 'Document expiring soon',
          body: 'Renew your insurance before it expires.',
          type: 'document',
          isRead: true,
          createdAt: DateTime(2026, 12, 3, 11),
        ),
        DriverNotification(
          id: 15,
          title: 'Top up not approved',
          body: 'Receipt could not be verified.',
          type: 'credit_top_up',
          isRead: true,
          createdAt: DateTime(2026, 12, 3, 10),
        ),
        DriverNotification(
          id: 16,
          title: 'Your passenger',
          body: 'I am near the gate.',
          type: 'chat',
          isRead: false,
          createdAt: DateTime(2026, 12, 3, 9, 30),
        ),
      ]);

      final assetCounts = <String, int>{};
      for (final svg in tester.widgetList<SvgPicture>(
        find.byType(SvgPicture),
      )) {
        expect(svg.colorFilter, isNull);
        expect(svg.width, 30);
        expect(svg.height, 30);
        expect(svg.fit, BoxFit.contain);
        final assetName = (svg.bytesLoader as AssetBytesLoader).assetName;
        assetCounts[assetName] = (assetCounts[assetName] ?? 0) + 1;
      }
      expect(assetCounts, {
        'assets/notifications/document-approved-icon.svg': 1,
        'assets/notifications/document-rejected-icon.svg': 2,
        'assets/credits/credits-topup-icon.svg': 1,
        'assets/notifications/passenger-message-icon.svg': 1,
      });
      expect(
        find.byWidgetPredicate(
          (widget) => widget is AppIcon && widget.icon == AppIcons.fileText,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is AppIcon && widget.icon == AppIcons.wallet,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('groups notifications into today and earlier', (tester) async {
    await show(tester, [
      DriverNotification(
        id: 2,
        title: 'Document approved',
        body: 'Your face photo was approved.',
        isRead: false,
        createdAt: DateTime(2026, 12, 3, 9),
      ),
      DriverNotification(
        id: 1,
        title: 'Document rejected',
        body: 'Upload clearer vehicle papers.',
        isRead: true,
        createdAt: DateTime(2026, 12, 1, 18),
      ),
    ]);

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Earlier'), findsOneWidget);
    expect(find.text('Dec 1'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Today')).dy,
      lessThan(tester.getTopLeft(find.text('Document approved')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Earlier')).dy,
      lessThan(tester.getTopLeft(find.text('Document rejected')).dy),
    );
  });

  test('a notification without a time is grouped as earlier', () {
    final groups = groupNotificationsByDay(const [
      DriverNotification(id: 1, title: 'Hi', body: 'Body', isRead: true),
    ], DateTime(2026, 12, 3));

    expect(groups.single.label, 'Earlier');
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

  testWidgets('tapping a credit top-up notification routes to credits', (
    tester,
  ) async {
    final repository = _MockRepository();
    final item = DriverNotification(
      id: 9,
      title: 'Top up approved',
      body: '200 credits were added to your account.',
      isRead: false,
      type: 'credit_top_up',
      createdAt: DateTime(2026, 12, 3, 14, 58),
    );
    when(() => repository.fetchPage()).thenAnswer(
      (_) async =>
          Ok(OffsetPage(items: [item], hasMore: false, nextOffset: null)),
    );
    when(() => repository.markRead(9)).thenAnswer((_) async => const Ok(null));
    final cubit = NotificationsCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();
    DriverNotification? opened;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: NotificationsPage(
            now: () => DateTime(2026, 12, 3, 15),
            onOpenNotification: (notification) => opened = notification,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Top up approved'));
    await tester.pump();

    expect(cubit.state.items.single.isRead, isTrue);
    expect(opened, item);
  });

  testWidgets('a driver answers a lost item report from the list', (
    tester,
  ) async {
    final repository = _MockRepository();
    when(() => repository.fetchPage()).thenAnswer(
      (_) async =>
          const Ok(OffsetPage(items: [], hasMore: false, nextOffset: null)),
    );
    when(repository.fetchLostItems).thenAnswer(
      (_) async => const Ok([
        LostItemRequest(
          id: 7,
          description: 'Black umbrella',
          pickupName: 'City Hall',
          dropoffName: 'Plaza Luz',
        ),
      ]),
    );
    when(
      () => repository.answerLostItem(
        reportId: 7,
        found: true,
        note: 'Message me to meet',
      ),
    ).thenAnswer((_) async => const Ok(null));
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

    expect(find.text('Black umbrella'), findsOneWidget);
    expect(find.text('City Hall to Plaza Luz'), findsOneWidget);
    expect(find.text('No notifications yet'), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey<String>('driver-lost-item-7-found')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('driver-lost-item-note')),
      'Message me to meet',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('driver-lost-item-send')),
    );
    await tester.pumpAndSettle();

    verify(
      () => repository.answerLostItem(
        reportId: 7,
        found: true,
        note: 'Message me to meet',
      ),
    ).called(1);
    expect(find.text('Black umbrella'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
