import 'dart:async';
import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/app/navigation/floating_tab_bar.dart';
import 'package:passenger/src/app/navigation/navigation_shell.dart';
import 'package:passenger/src/app/navigation/widgets/active_booking_banner.dart';
import 'package:passenger/src/app/navigation/widgets/pending_booking_banner.dart';
import 'package:passenger/src/app/passenger_realtime_lifecycle.dart';
import 'package:passenger/src/features/active_ride/active_ride_routes.dart';
import 'package:passenger/src/features/auth/domain/entities/session.dart';
import 'package:passenger/src/features/auth/domain/repositories/session_repository.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/booking/domain/entities/bid_session_trip.dart';
import 'package:passenger/src/features/booking/domain/entities/booking_draft.dart';
import 'package:passenger/src/features/booking/domain/entities/driver.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking_draft/booking_draft_cubit.dart';
import 'package:passenger/src/features/chat/chat_routes.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/inbox/domain/entities/inbox_notification.dart';
import 'package:passenger/src/features/inbox/domain/repositories/inbox_repository.dart';
import 'package:passenger/src/features/inbox/inbox_routes.dart';
import 'package:passenger/src/features/inbox/presentation/bloc/inbox_cubit.dart';
import 'package:passenger/src/features/inbox/presentation/bloc/inbox_state.dart';
import 'package:passenger/src/features/profile/profile_routes.dart';
import 'package:passenger/src/features/ride_history/ride_history_routes.dart';

void main() {
  testWidgets('realtime follows the passenger app lifecycle', (tester) async {
    final sessionBloc = SessionBloc(sessionRepository: _SessionRepositoryStub())
      ..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
    final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
    final connector = _TrackingRealtimeSocketConnector();
    final realtimeClient = RealtimeWebSocketClient(
      uri: Uri.parse('ws://localhost/realtime'),
      tokenProvider: () async => 'test-token',
      connector: connector,
      reconnectDelay: (_) => const Duration(minutes: 1),
    );
    final navigationCoordinator = TabNavigationCoordinator();
    final lifecycleCoordinator = AppLifecycleCoordinator();
    final realtimeLifecycle = PassengerRealtimeLifecycle(
      sessionBloc: sessionBloc,
      lifecycleCoordinator: lifecycleCoordinator,
      client: realtimeClient,
    );
    final router = _createRouter(
      inboxCubit,
      realtimeClient,
      navigationCoordinator,
      lifecycleCoordinator,
    );
    addTearDown(() async {
      router.dispose();
      await realtimeLifecycle.dispose();
      await sessionBloc.close();
      await inboxCubit.close();
      await realtimeClient.dispose();
      navigationCoordinator.dispose();
      await lifecycleCoordinator.dispose();
    });

    await tester.pumpWidget(
      BlocProvider<SessionBloc>.value(
        value: sessionBloc,
        child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(connector.connectionCount, 1);
    expect(realtimeClient.isConnected, isTrue);

    router.go(
      const TrackDriverRoute().location,
      extra: const TrackDriverRouteExtra.rideId('ride-1'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Track Driver Screen'), findsOneWidget);
    expect(find.byType(ShellLayout), findsNothing);
    expect(realtimeClient.isConnected, isTrue);
    expect(connector.closeCount, 0);

    lifecycleCoordinator.update(isForeground: false);
    await tester.pumpAndSettle();

    expect(realtimeClient.isConnected, isFalse);
    await tester.runAsync(() async {
      await Future<void>.delayed(Duration.zero);
    });
    expect(connector.closeCount, 1);

    lifecycleCoordinator.update(isForeground: true);
    await tester.pumpAndSettle();

    expect(connector.connectionCount, 2);
    expect(realtimeClient.isConnected, isTrue);

    sessionBloc.add(const SessionGuestRequested());
    await tester.pumpAndSettle();
    expect(realtimeClient.isConnected, isFalse);
  });

  testWidgets('tab changes, named navigation, and swipes stay synchronized', (
    tester,
  ) async {
    final sessionBloc = SessionBloc(sessionRepository: _SessionRepositoryStub())
      ..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
    final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
    final realtimeClient = RealtimeWebSocketClient(
      uri: Uri.parse('ws://localhost/realtime'),
      tokenProvider: () async => 'test-token',
      connector: _RealtimeSocketConnectorStub(),
    );
    final navigationCoordinator = TabNavigationCoordinator();
    final lifecycleCoordinator = AppLifecycleCoordinator();
    final router = _createRouter(
      inboxCubit,
      realtimeClient,
      navigationCoordinator,
      lifecycleCoordinator,
    );
    addTearDown(() async {
      router.dispose();
      await sessionBloc.close();
      await inboxCubit.close();
      await realtimeClient.dispose();
      navigationCoordinator.dispose();
      await lifecycleCoordinator.dispose();
    });

    await tester.pumpWidget(
      BlocProvider<SessionBloc>.value(
        value: sessionBloc,
        child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('home-page')), findsOneWidget);
    final tabBar = find.byType(FloatingTabBar);
    expect(tester.getSize(tabBar).height, FloatingTabBar.height);
    expect(
      find.descendant(of: tabBar, matching: find.byType(AnimatedScale)),
      findsNothing,
    );
    void expectStaticDestination(
      int index,
      String label, {
      bool selected = false,
    }) {
      final item = find.byKey(
        ValueKey<String>('passenger-floating-tab-item-$index'),
      );
      final labelWidget = tester.widget<Text>(
        find.descendant(of: item, matching: find.text(label)),
      );
      final iconWidget = tester.widget<Icon>(
        find.descendant(of: item, matching: find.byType(Icon)),
      );
      final inkWell = tester.widget<InkWell>(item);
      expect(
        labelWidget.style?.fontSize,
        AppTheme.main.textTheme.labelMedium?.fontSize,
      );
      expect(
        labelWidget.style?.fontWeight,
        selected ? AppFontWeight.strong : AppFontWeight.regular,
      );
      expect(iconWidget.size, AppSize.navigationIcon);
      expect(inkWell.splashFactory, NoSplash.splashFactory);
      expect(
        inkWell.overlayColor?.resolve({WidgetState.pressed}),
        Colors.transparent,
      );
      expect(
        inkWell.overlayColor?.resolve({WidgetState.hovered}),
        Colors.transparent,
      );
      expect(
        inkWell.overlayColor?.resolve({WidgetState.focused}),
        AppTheme.main.colorScheme.primary.withValues(alpha: 0.12),
      );
    }

    expectStaticDestination(0, 'Home', selected: true);
    expectStaticDestination(1, 'Activity');
    expectStaticDestination(2, 'Inbox');
    expectStaticDestination(3, 'Me');
    expect(tester.takeException(), isNull);
    final capsule = find.byKey(
      const ValueKey<String>('passenger-floating-tab-indicator-capsule'),
    );
    final homeCapsule = tester.getRect(capsule);

    final firstPreviewGesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey<String>('home-page'))),
    );
    await firstPreviewGesture.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('home-page')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('activity-page')), findsOneWidget);
    final dragging = tester.getRect(capsule);
    expect(dragging.center.dx, greaterThan(homeCapsule.center.dx));
    expect(dragging.width, greaterThan(homeCapsule.width));
    await firstPreviewGesture.moveBy(const Offset(100, 0));
    await firstPreviewGesture.up();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, HomeRoutes.fullHomePath);
    expect(tester.getRect(capsule), homeCapsule);

    await tester.tap(find.text('Activity'));
    await tester.pump();
    expect(router.state.uri.path, RideHistoryRoutes.fullRideHistoryPath);
    expect(find.byType(PageView), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 90));
    final inFlight = tester.getRect(capsule);
    await tester.pumpAndSettle();
    final activityCapsule = tester.getRect(capsule);
    expect(activityCapsule.size, homeCapsule.size);
    expect(inFlight.width, greaterThan(activityCapsule.width));
    expect(
      inFlight.center.dx,
      allOf(
        greaterThan(homeCapsule.center.dx),
        lessThan(activityCapsule.center.dx),
      ),
    );
    expect(
      activityCapsule.center.dx,
      closeTo(tester.getCenter(find.text('Activity')).dx, 0.1),
    );
    expectStaticDestination(0, 'Home');
    expectStaticDestination(1, 'Activity', selected: true);
    expect(find.byKey(const ValueKey<String>('activity-page')), findsOneWidget);

    final cancelGesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey<String>('activity-page'))),
    );
    await cancelGesture.moveBy(const Offset(100, 0));
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('home-page')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('activity-page')), findsOneWidget);
    await cancelGesture.up();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, RideHistoryRoutes.fullRideHistoryPath);
    expect(tester.getRect(capsule), activityCapsule);

    final commitGesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey<String>('activity-page'))),
    );
    await commitGesture.moveBy(const Offset(500, 0));
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('home-page')), findsOneWidget);
    await commitGesture.up();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, HomeRoutes.fullHomePath);
    expect(find.byKey(const ValueKey<String>('home-page')), findsOneWidget);
    expect(tester.getRect(capsule), homeCapsule);

    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Activity hides navigation down, reveals up and resets across tabs',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _SessionRepositoryStub(),
      )..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
      final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
      final realtimeClient = RealtimeWebSocketClient(
        uri: Uri.parse('ws://localhost/realtime'),
        tokenProvider: () async => 'test-token',
        connector: _RealtimeSocketConnectorStub(),
      );
      final navigation = TabNavigationCoordinator();
      final lifecycle = AppLifecycleCoordinator();
      final controller = ScrollController();
      final itemCount = ValueNotifier(100);
      final accessible = ValueNotifier(false);
      final router = _createRouter(
        inboxCubit,
        realtimeClient,
        navigation,
        lifecycle,
        initialLocation: RideHistoryRoutes.fullRideHistoryPath,
        homePage: ListView.builder(
          key: const ValueKey('scrolling-home'),
          itemCount: 100,
          itemBuilder: (_, index) =>
              SizedBox(height: 70, child: Text('Home $index')),
        ),
        activityPage: ValueListenableBuilder<int>(
          valueListenable: itemCount,
          builder: (_, count, _) => ListView.builder(
            key: const ValueKey('scrolling-activity'),
            controller: controller,
            itemCount: count,
            itemBuilder: (_, index) =>
                SizedBox(height: 70, child: Text('Ride $index')),
          ),
        ),
      );
      addTearDown(() async {
        router.dispose();
        controller.dispose();
        itemCount.dispose();
        accessible.dispose();
        await sessionBloc.close();
        await inboxCubit.close();
        await realtimeClient.dispose();
        navigation.dispose();
        await lifecycle.dispose();
      });
      await tester.pumpWidget(
        BlocProvider<SessionBloc>.value(
          value: sessionBloc,
          child: MaterialApp.router(
            theme: AppTheme.main,
            routerConfig: router,
            builder: (context, child) => ValueListenableBuilder<bool>(
              valueListenable: accessible,
              builder: (_, enabled, _) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  accessibleNavigation: enabled,
                  disableAnimations: enabled,
                ),
                child: child!,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Offset offset() => tester
          .widget<AnimatedSlide>(
            find.byKey(const ValueKey('passenger-tab-bar-visibility')),
          )
          .offset;
      double revealPosition() => tester
          .widget<SlideTransition>(
            find
                .descendant(
                  of: find.byKey(
                    const ValueKey('passenger-tab-bar-visibility'),
                  ),
                  matching: find.byType(SlideTransition),
                )
                .first,
          )
          .position
          .value
          .dy;
      final list = find.byKey(const ValueKey('scrolling-activity'));
      expect(offset(), Offset.zero);
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(offset(), const Offset(0, 1));
      expect(find.text('Inbox').hitTestable(), findsNothing);
      itemCount.value = 150;
      await tester.pumpAndSettle();
      expect(
        offset(),
        const Offset(0, 1),
        reason: 'appending another page keeps the current visibility',
      );
      final gesture = await tester.startGesture(tester.getCenter(list));
      await gesture.moveBy(const Offset(0, 25));
      await gesture.moveBy(const Offset(0, 5));
      await tester.pump();
      expect(
        offset(),
        Offset.zero,
        reason: 'a small upward reversal restores navigation immediately',
      );
      await gesture.up();
      await tester.pumpAndSettle();
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(offset(), const Offset(0, 1));
      final tabSwipe = await tester.startGesture(tester.getCenter(list));
      await tabSwipe.moveBy(const Offset(100, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        revealPosition(),
        allOf(greaterThan(0), lessThan(1)),
        reason: 'navigation reveals smoothly before the tab swipe settles',
      );
      expect(
        find.text('Inbox').hitTestable(),
        findsOneWidget,
        reason: 'navigation is visible while the tab swipe is still underway',
      );
      await tabSwipe.moveBy(const Offset(-100, 0));
      await tabSwipe.up();
      await tester.pumpAndSettle();
      await tester.drag(list, const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(offset(), const Offset(0, 1));
      router.go(const HomeRoute().location);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        revealPosition(),
        allOf(greaterThan(0), lessThan(1)),
        reason: 'route changes animate the reveal instead of popping in',
      );
      expect(
        find.text('Inbox').hitTestable(),
        findsOneWidget,
        reason: 'route changes start revealing navigation without waiting for the page',
      );
      await tester.pumpAndSettle();
      expect(offset(), Offset.zero);
      await tester.drag(
        find.byKey(const ValueKey('scrolling-home')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(
        offset(),
        Offset.zero,
        reason: 'other tabs keep navigation visible',
      );
      await tester.tap(find.text('Activity'));
      await tester.pumpAndSettle();
      expect(offset(), Offset.zero);
      expect(
        controller.offset,
        greaterThan(0),
        reason: 'returning to Activity preserves list position',
      );
      await tester.drag(list, const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(offset(), const Offset(0, 1));
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      expect(
        offset(),
        Offset.zero,
        reason: 'returning to the top restores navigation',
      );
      accessible.value = true;
      await tester.pumpAndSettle();
      await tester.drag(list, const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(
        offset(),
        Offset.zero,
        reason: 'accessible navigation stays available',
      );
      expect(
        tester
            .widget<AnimatedSlide>(
              find.byKey(const ValueKey('passenger-tab-bar-visibility')),
            )
            .duration,
        Duration.zero,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('guest sessions stay on Home and cannot swipe to another tab', (
    tester,
  ) async {
    final sessionBloc = SessionBloc(sessionRepository: _SessionRepositoryStub())
      ..add(const SessionGuestRequested());
    final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
    final realtimeClient = RealtimeWebSocketClient(
      uri: Uri.parse('ws://localhost/realtime'),
      tokenProvider: () async => 'test-token',
      connector: _RealtimeSocketConnectorStub(),
    );
    final navigationCoordinator = TabNavigationCoordinator();
    final lifecycleCoordinator = AppLifecycleCoordinator();
    final router = _createRouter(
      inboxCubit,
      realtimeClient,
      navigationCoordinator,
      lifecycleCoordinator,
      initialLocation: RideHistoryRoutes.fullRideHistoryPath,
    );
    addTearDown(() async {
      router.dispose();
      await sessionBloc.close();
      await inboxCubit.close();
      await realtimeClient.dispose();
      navigationCoordinator.dispose();
      await lifecycleCoordinator.dispose();
    });

    await tester.pumpWidget(
      BlocProvider<SessionBloc>.value(
        value: sessionBloc,
        child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(router.state.uri.path, HomeRoutes.fullHomePath);
    expect(find.byType(FloatingTabBar), findsNothing);
    expect(find.text('View all'), findsNothing);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey<String>('home-page'))),
    );
    await gesture.moveBy(const Offset(-500, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(router.state.uri.path, HomeRoutes.fullHomePath);
    expect(navigationCoordinator.selectedIndex, 0);
    expect(find.byKey(const ValueKey<String>('home-page')), findsOneWidget);
  });

  testWidgets(
    'blends waiting booking status into FloatingTabBar across tabs and opens active request',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _SessionRepositoryStub(),
      )..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
      final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
      final realtimeClient = RealtimeWebSocketClient(
        uri: Uri.parse('ws://localhost/realtime'),
        tokenProvider: () async => 'test-token',
        connector: _RealtimeSocketConnectorStub(),
      );
      final navigationCoordinator = TabNavigationCoordinator();
      final lifecycleCoordinator = AppLifecycleCoordinator();
      final bookingBloc = _MockBookingBloc();
      const activeSearch = ActiveDriverSearch(
        trip: BidSessionTrip(
          fare: 45,
          destination: Place(
            id: 'dest-1',
            name: 'Robinsons Place',
            fullAddress: 'Robinsons Place Mall',
            latitude: 7.83,
            longitude: 123.44,
          ),
          distance: '2.4 km',
          duration: '6 min',
          pickupAddress: 'Main Plaza',
        ),
        pickupLat: 7.82,
        pickupLng: 123.43,
        distanceKm: 2.4,
        durationMinutes: 6,
      );
      const driver = Driver(
        id: '7',
        name: 'Kuya Ben',
        vehicleType: 'Tricycle',
        plateNumber: 'XYZ 999',
        rating: 4.9,
        lat: 7.821,
        lng: 123.431,
        distanceKm: 0.4,
        etaMinutes: 2,
        score: 98,
      );
      when(() => bookingBloc.state).thenReturn(
        const BookingOffersReceived(
          offers: [],
          isDirect: true,
          targetDriver: driver,
          sessionId: 'session-1',
        ),
      );
      when(() => bookingBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => bookingBloc.activeDriverSearch).thenReturn(activeSearch);
      when(() => bookingBloc.retryableDriverSearch).thenReturn(null);

      FindingDriverRouteExtra? pushedFindingExtra;
      final router = _createRouter(
        inboxCubit,
        realtimeClient,
        navigationCoordinator,
        lifecycleCoordinator,
        bookingBloc: bookingBloc,
        onFindingDriverOpened: (extra) => pushedFindingExtra = extra,
      );
      addTearDown(() async {
        router.dispose();
        await sessionBloc.close();
        await inboxCubit.close();
        await realtimeClient.dispose();
        navigationCoordinator.dispose();
        await lifecycleCoordinator.dispose();
      });

      await tester.pumpWidget(
        BlocProvider<SessionBloc>.value(
          value: sessionBloc,
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );
      await tester.pump();
      await tester.pump();

      final tabBar = find.byType(FloatingTabBar);
      expect(
        find.descendant(of: tabBar, matching: find.byType(ActiveBookingBanner)),
        findsOneWidget,
      );
      expect(find.text('Waiting for driver'), findsOneWidget);
      expect(find.text('Kuya Ben • Robinsons Place'), findsOneWidget);

      await tester.tap(find.text('Activity'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        find.descendant(of: tabBar, matching: find.byType(ActiveBookingBanner)),
        findsOneWidget,
      );

      await tester.tap(find.text('View'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Finding Driver Screen'), findsOneWidget);
      expect(pushedFindingExtra?.distanceKm, 2.4);
      expect(pushedFindingExtra?.durationMinutes, 6.0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'surfaces driver timeout indicator in FloatingTabBar without opening Inbox and supports dismiss',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _SessionRepositoryStub(),
      )..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
      final inboxRepo = _CountingInboxRepositoryStub();
      final inboxCubit = InboxCubit(inboxRepository: inboxRepo);
      final realtimeClient = RealtimeWebSocketClient(
        uri: Uri.parse('ws://localhost/realtime'),
        tokenProvider: () async => 'test-token',
        connector: _RealtimeSocketConnectorStub(),
      );
      final navigationCoordinator = TabNavigationCoordinator();
      final lifecycleCoordinator = AppLifecycleCoordinator();
      final bookingBloc = _MockBookingBloc();
      final bookingController = StreamController<BookingState>.broadcast();
      const retrySearch = ActiveDriverSearch(
        trip: BidSessionTrip(
          fare: 35,
          destination: Place(
            id: 'dest-2',
            name: 'City Hall',
            fullAddress: 'City Hall',
            latitude: 7.84,
            longitude: 123.45,
          ),
          distance: '1.8 km',
          duration: '5 min',
          pickupAddress: 'Main Plaza',
        ),
        pickupLat: 7.82,
        pickupLng: 123.43,
        distanceKm: 1.8,
        durationMinutes: 5,
      );

      BookingState currentBookingState = const BookingSearching(
        isDirect: true,
        sessionId: 'session-2',
      );
      when(() => bookingBloc.state).thenAnswer((_) => currentBookingState);
      when(() => bookingBloc.stream)
          .thenAnswer((_) => bookingController.stream);
      when(() => bookingBloc.activeDriverSearch).thenAnswer(
        (_) => currentBookingState is BookingSearching ? retrySearch : null,
      );
      when(() => bookingBloc.retryableDriverSearch).thenAnswer(
        (_) => currentBookingState is BookingFailure ? retrySearch : null,
      );
      when(() => bookingBloc.add(const ResetBookingEvent())).thenAnswer((_) {
        currentBookingState = const BookingInitial();
        bookingController.add(currentBookingState);
      });

      final router = _createRouter(
        inboxCubit,
        realtimeClient,
        navigationCoordinator,
        lifecycleCoordinator,
        bookingBloc: bookingBloc,
      );
      addTearDown(() async {
        router.dispose();
        await bookingController.close();
        await sessionBloc.close();
        await inboxCubit.close();
        await realtimeClient.dispose();
        navigationCoordinator.dispose();
        await lifecycleCoordinator.dispose();
      });

      await tester.pumpWidget(
        BlocProvider<SessionBloc>.value(
          value: sessionBloc,
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );
      await tester.pump();
      await tester.pump();
      final initialFetches = inboxRepo.fetchCount;

      currentBookingState = const BookingFailure(
        'This request expired before a driver accepted it.',
        isRequestExpired: true,
        sessionId: 'session-2',
      );
      bookingController.add(currentBookingState);
      await tester.pump();
      await tester.pump();

      expect(find.text('No driver accepted'), findsOneWidget);
      expect(find.text('No driver responded for City Hall.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(inboxRepo.fetchCount, greaterThan(initialFetches));

      await tester.tap(find.byKey(const Key('active-booking-banner-dismiss')));
      await tester.pump();
      await tester.pump();

      expect(find.byType(ActiveBookingBanner), findsNothing);
      verify(() => bookingBloc.add(const ResetBookingEvent())).called(1);
    },
  );

  testWidgets(
    'shows Driver accepted banner in FloatingTabBar and resumes matched ride',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _SessionRepositoryStub(),
      )..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
      final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
      final realtimeClient = RealtimeWebSocketClient(
        uri: Uri.parse('ws://localhost/realtime'),
        tokenProvider: () async => 'test-token',
        connector: _RealtimeSocketConnectorStub(),
      );
      final navigationCoordinator = TabNavigationCoordinator();
      final lifecycleCoordinator = AppLifecycleCoordinator();
      final bookingBloc = _MockBookingBloc();
      when(() => bookingBloc.state).thenReturn(
        const BookingDriverMatched(
          rideId: 'ride-77',
          matchResult: DriverMatchResult(
            driverId: 'driver-7',
            driverName: 'Kuya Ben',
            vehicleType: 'Sedan',
            plateNumber: 'ABC 123',
            proposedFare: 50,
          ),
        ),
      );
      when(() => bookingBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => bookingBloc.activeDriverSearch).thenReturn(null);
      when(() => bookingBloc.retryableDriverSearch).thenReturn(null);

      String? resumedRideId;
      final router = _createRouter(
        inboxCubit,
        realtimeClient,
        navigationCoordinator,
        lifecycleCoordinator,
        bookingBloc: bookingBloc,
        onTrackDriverOpened: (rideId) => resumedRideId = rideId,
      );
      addTearDown(() async {
        router.dispose();
        await sessionBloc.close();
        await inboxCubit.close();
        await realtimeClient.dispose();
        navigationCoordinator.dispose();
        await lifecycleCoordinator.dispose();
      });

      await tester.pumpWidget(
        BlocProvider<SessionBloc>.value(
          value: sessionBloc,
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Driver accepted'), findsOneWidget);
      expect(find.text('Kuya Ben is on the way.'), findsOneWidget);
      await tester.tap(find.text('Resume trip'));
      await tester.pumpAndSettle();

      expect(resumedRideId, 'ride-77');
    },
  );

  testWidgets(
    'merges pending booking draft into FloatingTabBar across tabs and supports continue and dismiss',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _SessionRepositoryStub(),
      )..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
      final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
      final realtimeClient = RealtimeWebSocketClient(
        uri: Uri.parse('ws://localhost/realtime'),
        tokenProvider: () async => 'test-token',
        connector: _RealtimeSocketConnectorStub(),
      );
      final navigationCoordinator = TabNavigationCoordinator();
      final lifecycleCoordinator = AppLifecycleCoordinator();
      final draftCubit = BookingDraftCubit()
        ..save(
          const BookingDraft(
            destination: Place(
              id: 'dest-cafe',
              name: 'Cafe at Mountain View',
              fullAddress: 'Mountain View',
              latitude: 7.83,
              longitude: 123.44,
            ),
            pickupAddress: 'Main Plaza',
            tipAmount: 15,
            notes: 'Gate 2',
          ),
        );

      RideSelectionRouteExtra? openedExtra;
      Map<String, String>? openedQuery;
      final router = _createRouter(
        inboxCubit,
        realtimeClient,
        navigationCoordinator,
        lifecycleCoordinator,
        bookingDraftCubit: draftCubit,
        onRideSelectionOpened: (extra, query) {
          openedExtra = extra;
          openedQuery = query;
        },
      );
      addTearDown(() async {
        router.dispose();
        await sessionBloc.close();
        await inboxCubit.close();
        await draftCubit.close();
        await realtimeClient.dispose();
        navigationCoordinator.dispose();
        await lifecycleCoordinator.dispose();
      });

      await tester.pumpWidget(
        BlocProvider<SessionBloc>.value(
          value: sessionBloc,
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(FloatingTabBar),
          matching: find.byType(PendingBookingBanner),
        ),
        findsOneWidget,
      );
      expect(find.text('Continue your booking'), findsOneWidget);
      expect(find.text('Cafe at Mountain View'), findsOneWidget);

      await tester.tap(find.text('Activity'));
      await tester.pumpAndSettle();
      expect(find.text('Continue your booking'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Ride Selection Screen'), findsOneWidget);
      expect(draftCubit.state.draft, isNull);
      expect(openedExtra?.destination.name, 'Cafe at Mountain View');
      expect(openedExtra?.tipAmount, 15);
      expect(openedExtra?.notes, 'Gate 2');
      expect(openedQuery?['pickupAddress'], 'Main Plaza');

      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(PendingBookingBanner), findsNothing);

      draftCubit.save(
        const BookingDraft(
          destination: Place(
            id: 'dest-park',
            name: 'Charleston Park',
            fullAddress: 'Mountain View',
            latitude: 7.84,
            longitude: 123.45,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Charleston Park'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pending-booking-banner-dismiss')));
      await tester.pumpAndSettle();
      expect(draftCubit.state.draft, isNull);
      expect(find.byType(PendingBookingBanner), findsNothing);
    },
  );

  testWidgets(
    'shows the waiting booking banner beside the rail on wide screens',
    (tester) async {
      tester.view
        ..physicalSize = const Size(1024, 768)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final sessionBloc = SessionBloc(
        sessionRepository: _SessionRepositoryStub(),
      )..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
      final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
      final realtimeClient = RealtimeWebSocketClient(
        uri: Uri.parse('ws://localhost/realtime'),
        tokenProvider: () async => 'test-token',
        connector: _RealtimeSocketConnectorStub(),
      );
      final navigationCoordinator = TabNavigationCoordinator();
      final lifecycleCoordinator = AppLifecycleCoordinator();
      final bookingBloc = _MockBookingBloc();
      const activeSearch = ActiveDriverSearch(
        trip: BidSessionTrip(
          fare: 45,
          destination: Place(
            id: 'dest-1',
            name: 'Robinsons Place',
            fullAddress: 'Robinsons Place Mall',
            latitude: 7.83,
            longitude: 123.44,
          ),
          distance: '2.4 km',
          duration: '6 min',
          pickupAddress: 'Main Plaza',
        ),
        pickupLat: 7.82,
        pickupLng: 123.43,
        distanceKm: 2.4,
        durationMinutes: 6,
      );
      when(() => bookingBloc.state).thenReturn(
        const BookingSearching(sessionId: 'session-1', isDirect: false),
      );
      when(() => bookingBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => bookingBloc.hasActiveDriverSearch).thenReturn(true);
      when(() => bookingBloc.activeDriverSearch).thenReturn(activeSearch);
      when(() => bookingBloc.retryableDriverSearch).thenReturn(null);

      FindingDriverRouteExtra? pushedFindingExtra;
      final router = _createRouter(
        inboxCubit,
        realtimeClient,
        navigationCoordinator,
        lifecycleCoordinator,
        bookingBloc: bookingBloc,
        onFindingDriverOpened: (extra) => pushedFindingExtra = extra,
      );
      addTearDown(() async {
        router.dispose();
        await sessionBloc.close();
        await inboxCubit.close();
        await realtimeClient.dispose();
        navigationCoordinator.dispose();
        await lifecycleCoordinator.dispose();
      });

      await tester.pumpWidget(
        BlocProvider<SessionBloc>.value(
          value: sessionBloc,
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(FloatingTabBar), findsNothing);
      final wideBanner = find.byKey(
        const ValueKey('passenger-wide-status-banner'),
      );
      expect(
        find.descendant(
          of: wideBanner,
          matching: find.byType(ActiveBookingBanner),
        ),
        findsOneWidget,
      );
      expect(find.text('Searching for a driver'), findsOneWidget);

      await tester.tap(find.text('View'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Finding Driver Screen'), findsOneWidget);
      expect(pushedFindingExtra?.distanceKm, 2.4);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'keeps active booking banner prioritized over a pending booking draft',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _SessionRepositoryStub(),
      )..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
      final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
      final realtimeClient = RealtimeWebSocketClient(
        uri: Uri.parse('ws://localhost/realtime'),
        tokenProvider: () async => 'test-token',
        connector: _RealtimeSocketConnectorStub(),
      );
      final navigationCoordinator = TabNavigationCoordinator();
      final lifecycleCoordinator = AppLifecycleCoordinator();
      final bookingBloc = _MockBookingBloc();
      when(() => bookingBloc.state).thenReturn(
        const BookingSearching(sessionId: 'session-1', isDirect: false),
      );
      when(() => bookingBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => bookingBloc.hasActiveDriverSearch).thenReturn(true);
      when(() => bookingBloc.activeDriverSearch).thenReturn(null);
      when(() => bookingBloc.retryableDriverSearch).thenReturn(null);

      final draftCubit = BookingDraftCubit()
        ..save(
          const BookingDraft(
            destination: Place(
              id: 'dest-cafe',
              name: 'Cafe at Mountain View',
              fullAddress: 'Mountain View',
              latitude: 7.83,
              longitude: 123.44,
            ),
          ),
        );

      final router = _createRouter(
        inboxCubit,
        realtimeClient,
        navigationCoordinator,
        lifecycleCoordinator,
        bookingBloc: bookingBloc,
        bookingDraftCubit: draftCubit,
      );
      addTearDown(() async {
        router.dispose();
        await sessionBloc.close();
        await inboxCubit.close();
        await draftCubit.close();
        await realtimeClient.dispose();
        navigationCoordinator.dispose();
        await lifecycleCoordinator.dispose();
      });

      await tester.pumpWidget(
        BlocProvider<SessionBloc>.value(
          value: sessionBloc,
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(ActiveBookingBanner), findsOneWidget);
      expect(find.byType(PendingBookingBanner), findsNothing);
    },
  );

  testWidgets(
    'shows active nearby driver search in FloatingTabBar and supports view and cancel',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _SessionRepositoryStub(),
      )..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
      final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
      final realtimeClient = RealtimeWebSocketClient(
        uri: Uri.parse('ws://localhost/realtime'),
        tokenProvider: () async => 'test-token',
        connector: _RealtimeSocketConnectorStub(),
      );
      final navigationCoordinator = TabNavigationCoordinator();
      final lifecycleCoordinator = AppLifecycleCoordinator();
      const trip = BidSessionTrip(
        fare: 27.72,
        destination: Place(
          id: 'dest-cafe',
          name: 'Cafe at Mountain View',
          fullAddress: 'Mountain View',
          latitude: 7.83,
          longitude: 123.44,
        ),
        distance: '1.4 km',
        duration: '5 min',
        pickupAddress: 'Main Plaza',
      );
      const activeSearch = ActiveDriverSearch(
        trip: trip,
        pickupLat: 7.82,
        pickupLng: 123.43,
        distanceKm: 1.4,
        durationMinutes: 5,
      );
      final bookingBloc = _MockBookingBloc();
      when(() => bookingBloc.state).thenReturn(
        const BookingFindingNearbyDrivers(
          trip: trip,
          pickupLat: 7.82,
          pickupLng: 123.43,
          distanceKm: 1.4,
          durationMinutes: 5,
        ),
      );
      when(() => bookingBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => bookingBloc.hasActiveDriverSearch).thenReturn(true);
      when(() => bookingBloc.activeDriverSearch).thenReturn(activeSearch);
      when(() => bookingBloc.retryableDriverSearch).thenReturn(null);

      FindingDriverRouteExtra? openedExtra;
      final router = _createRouter(
        inboxCubit,
        realtimeClient,
        navigationCoordinator,
        lifecycleCoordinator,
        bookingBloc: bookingBloc,
        onFindingDriverOpened: (extra) => openedExtra = extra,
      );
      addTearDown(() async {
        router.dispose();
        await sessionBloc.close();
        await inboxCubit.close();
        await realtimeClient.dispose();
        navigationCoordinator.dispose();
        await lifecycleCoordinator.dispose();
      });

      await tester.pumpWidget(
        BlocProvider<SessionBloc>.value(
          value: sessionBloc,
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(FloatingTabBar),
          matching: find.byType(ActiveBookingBanner),
        ),
        findsOneWidget,
      );
      expect(find.text('Looking for drivers'), findsOneWidget);
      expect(find.text('To Cafe at Mountain View'), findsOneWidget);

      await tester.tap(find.text('View'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Finding Driver Screen'), findsOneWidget);
      expect(openedExtra?.destination.name, 'Cafe at Mountain View');

      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('active-booking-banner-dismiss')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Cancel driver search?'), findsOneWidget);
      verifyNever(() => bookingBloc.add(const CancelBookingEvent()));

      await tester.tap(
        find.byKey(const ValueKey<String>('keep-booking-button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      verifyNever(() => bookingBloc.add(const CancelBookingEvent()));

      await tester.tap(find.byKey(const Key('active-booking-banner-dismiss')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(
        find.byKey(const ValueKey<String>('confirm-cancel-booking-button')),
      );
      await tester.pump();
      verify(() => bookingBloc.add(const CancelBookingEvent())).called(1);
      expect(find.byType(SnackBar), findsNothing);
    },
  );

  testWidgets(
    'updates floating tab bar from Looking for drivers to No driver found when nearby search times out',
    (tester) async {
      registerFallbackValue(const ResetBookingEvent());
      final sessionBloc = SessionBloc(
        sessionRepository: _SessionRepositoryStub(),
      )..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
      final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
      final realtimeClient = RealtimeWebSocketClient(
        uri: Uri.parse('ws://localhost/realtime'),
        tokenProvider: () async => 'test-token',
        connector: _RealtimeSocketConnectorStub(),
      );
      final navigationCoordinator = TabNavigationCoordinator();
      final lifecycleCoordinator = AppLifecycleCoordinator();
      final bookingBloc = _MockBookingBloc();
      final bookingController = StreamController<BookingState>.broadcast();
      const trip = BidSessionTrip(
        fare: 27.72,
        destination: Place(
          id: 'dest-cafe',
          name: 'Cafe at Mountain View',
          fullAddress: 'Mountain View',
          latitude: 7.83,
          longitude: 123.44,
        ),
        distance: '1.4 km',
        duration: '5 min',
        pickupAddress: 'Main Plaza',
      );
      const searchContext = ActiveDriverSearch(
        trip: trip,
        pickupLat: 7.82,
        pickupLng: 123.43,
        distanceKm: 1.4,
        durationMinutes: 5,
      );
      BookingState currentState = const BookingFindingNearbyDrivers(
        trip: trip,
        pickupLat: 7.82,
        pickupLng: 123.43,
        distanceKm: 1.4,
        durationMinutes: 5,
        hasLoaded: true,
      );
      when(() => bookingBloc.state).thenAnswer((_) => currentState);
      when(() => bookingBloc.stream)
          .thenAnswer((_) => bookingController.stream);
      when(() => bookingBloc.hasActiveDriverSearch)
          .thenAnswer((_) => currentState is BookingFindingNearbyDrivers);
      when(() => bookingBloc.activeDriverSearch).thenAnswer(
        (_) =>
            currentState is BookingFindingNearbyDrivers ? searchContext : null,
      );
      when(() => bookingBloc.retryableDriverSearch).thenAnswer(
        (_) => currentState is BookingFailure ? searchContext : null,
      );
      var findingDriverOpened = false;

      final router = _createRouter(
        inboxCubit,
        realtimeClient,
        navigationCoordinator,
        lifecycleCoordinator,
        bookingBloc: bookingBloc,
        onFindingDriverOpened: (_) => findingDriverOpened = true,
      );
      addTearDown(() async {
        router.dispose();
        await bookingController.close();
        await sessionBloc.close();
        await inboxCubit.close();
        await realtimeClient.dispose();
        navigationCoordinator.dispose();
        await lifecycleCoordinator.dispose();
      });

      await tester.pumpWidget(
        BlocProvider<SessionBloc>.value(
          value: sessionBloc,
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Looking for drivers'), findsOneWidget);

      currentState = const BookingFailure(
        'No drivers nearby',
        isNoDriverFound: true,
      );
      bookingController.add(currentState);
      await tester.pump();
      await tester.pump();

      expect(find.text('No driver found'), findsOneWidget);
      expect(
        find.text('No drivers available for Cafe at Mountain View.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();

      final retried = verify(() => bookingBloc.add(captureAny()))
          .captured
          .single;
      expect(
        retried,
        isA<StartNearbyDriverSearchEvent>()
            .having((event) => event.trip, 'trip', trip)
            .having((event) => event.pickupLat, 'pickupLat', 7.82)
            .having((event) => event.pickupLng, 'pickupLng', 123.43),
      );
      expect(findingDriverOpened, isFalse);
    },
  );

  testWidgets('a trip update shows up in the inbox while the app is open', (
    tester,
  ) async {
    final sessionBloc = SessionBloc(sessionRepository: _SessionRepositoryStub())
      ..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
    final inboxRepository = _InboxRepositoryStub();
    final inboxCubit = InboxCubit(inboxRepository: inboxRepository);
    final connector = _MessageSocketConnector();
    final realtimeClient = RealtimeWebSocketClient(
      uri: Uri.parse('ws://localhost/realtime'),
      tokenProvider: () async => 'test-token',
      connector: connector,
    );
    final navigationCoordinator = TabNavigationCoordinator();
    final lifecycleCoordinator = AppLifecycleCoordinator();
    final router = _createRouter(
      inboxCubit,
      realtimeClient,
      navigationCoordinator,
      lifecycleCoordinator,
    );
    addTearDown(() async {
      router.dispose();
      await sessionBloc.close();
      await inboxCubit.close();
      await realtimeClient.dispose();
      navigationCoordinator.dispose();
      await lifecycleCoordinator.dispose();
    });
    await tester.pumpWidget(
      BlocProvider<SessionBloc>.value(
        value: sessionBloc,
        child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await realtimeClient.start();

    inboxRepository.notifications = [
      InboxNotification(
        id: '1',
        title: 'Driver arrived',
        message: 'Your driver is waiting at the pickup.',
        timestamp: DateTime(2026, 12, 23),
        type: 'ride',
        isRead: false,
      ),
    ];
    connector.send({
      'id': 'status-1',
      'type': 'ride.status.changed',
      'version': 1,
      'occurred_at': '2026-12-23T12:00:00Z',
      'scope': {'ride_id': '70', 'passenger_id': 'passenger-1'},
      'payload': {
        'ride': {'id': 70, 'status': 'arrived'},
      },
    });
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(
      (inboxCubit.state as InboxLoadedState).notifications.single.title,
      'Driver arrived',
    );
  });

  testWidgets('a message for the open chat is not added to the inbox', (
    tester,
  ) async {
    final sessionBloc = SessionBloc(sessionRepository: _SessionRepositoryStub())
      ..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
    final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
    final connector = _MessageSocketConnector();
    final realtimeClient = RealtimeWebSocketClient(
      uri: Uri.parse('ws://localhost/realtime'),
      tokenProvider: () async => 'test-token',
      connector: connector,
    );
    final navigationCoordinator = TabNavigationCoordinator();
    final lifecycleCoordinator = AppLifecycleCoordinator();
    final router = _createRouter(
      inboxCubit,
      realtimeClient,
      navigationCoordinator,
      lifecycleCoordinator,
    );
    addTearDown(() async {
      router.dispose();
      await sessionBloc.close();
      await inboxCubit.close();
      await realtimeClient.dispose();
      navigationCoordinator.dispose();
      await lifecycleCoordinator.dispose();
    });
    await tester.pumpWidget(
      BlocProvider<SessionBloc>.value(
        value: sessionBloc,
        child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await realtimeClient.start();

    List<(String, String)> inbox() => switch (inboxCubit.state) {
      InboxLoadedState(:final notifications) => [
        for (final item in notifications) (item.title, item.message),
      ],
      _ => const [],
    };

    connector.send(_chatEvent('message-1', text: '', hasImage: true));
    await tester.pumpAndSettle();
    expect(inbox(), [('New message from your driver', 'Sent a photo')]);

    unawaited(
      router.push<void>(
        ChatRoutes.fullDriverChatPath,
        extra: const DriverChatRouteExtra(
          roomId: 'ride-1',
          userId: 'passenger-1',
        ),
      ),
    );
    await tester.pumpAndSettle();
    connector.send(_chatEvent('message-2', text: 'I am here'));
    await tester.pumpAndSettle();
    expect(inbox(), hasLength(1));

    router.pop();
    await tester.pumpAndSettle();
    connector.send(_chatEvent('message-3', text: 'I am here'));
    await tester.pumpAndSettle();
    expect(inbox(), hasLength(2));
    expect(inbox(), contains(('New message from your driver', 'I am here')));
  });

  testWidgets('warns on session expiry but stays quiet after a sign-out', (
    tester,
  ) async {
    final sessionBloc = SessionBloc(sessionRepository: _SessionRepositoryStub())
      ..add(const SessionAuthenticatedRequested(passengerId: 'passenger-1'));
    final inboxCubit = InboxCubit(inboxRepository: _InboxRepositoryStub());
    final realtimeClient = RealtimeWebSocketClient(
      uri: Uri.parse('ws://localhost/realtime'),
      tokenProvider: () async => 'test-token',
      connector: _RealtimeSocketConnectorStub(),
    );
    final navigationCoordinator = TabNavigationCoordinator();
    final lifecycleCoordinator = AppLifecycleCoordinator();
    final router = _createRouter(
      inboxCubit,
      realtimeClient,
      navigationCoordinator,
      lifecycleCoordinator,
    );
    addTearDown(() async {
      router.dispose();
      await sessionBloc.close();
      await inboxCubit.close();
      await realtimeClient.dispose();
      navigationCoordinator.dispose();
      await lifecycleCoordinator.dispose();
    });

    await tester.pumpWidget(
      BlocProvider<SessionBloc>.value(
        value: sessionBloc,
        child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    sessionBloc.add(const SessionGuestRequested(expired: true));
    await tester.pumpAndSettle();
    expect(find.text('Session expired. Sign in again.'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(SnackBar)))
        .removeCurrentSnackBar();
    await tester.pump();

    sessionBloc.add(
      const SessionAuthenticatedRequested(passengerId: 'passenger-1'),
    );
    await tester.pumpAndSettle();
    sessionBloc.add(const SessionLogoutRequested());
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });
}

Map<String, Object?> _chatEvent(
  String id, {
  required String text,
  bool hasImage = false,
}) => {
  'id': id,
  'type': 'chat.message.created',
  'version': 1,
  'occurred_at': '2026-12-23T12:00:00Z',
  'scope': {
    'room_id': 'ride-1',
    'passenger_id': 'passenger-1',
    'driver_id': '8',
  },
  'payload': {
    'id': id,
    'room_id': 'ride-1',
    'sender_id': '8',
    'text': text,
    'has_image': hasImage,
  },
};

GoRouter _createRouter(
  InboxCubit inboxCubit,
  RealtimeWebSocketClient realtimeClient,
  TabNavigationCoordinator navigationCoordinator,
  AppLifecycleCoordinator lifecycleCoordinator, {
  String initialLocation = HomeRoutes.fullHomePath,
  Widget? activityPage,
  Widget? homePage,
  BookingBloc? bookingBloc,
  BookingDraftCubit? bookingDraftCubit,
  ValueChanged<FindingDriverRouteExtra>? onFindingDriverOpened,
  ValueChanged<String?>? onTrackDriverOpened,
  void Function(RideSelectionRouteExtra extra, Map<String, String> query)?
  onRideSelectionOpened,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: const FindingDriverRoute().location,
        pageBuilder: (_, state) {
          onFindingDriverOpened?.call(state.extra! as FindingDriverRouteExtra);
          return AppTransitionPage<void>.modal(
            key: state.pageKey,
            child: const Scaffold(body: Text('Finding Driver Screen')),
          );
        },
      ),
      GoRoute(
        path: const RideSelectionRoute().location,
        builder: (_, state) {
          onRideSelectionOpened?.call(
            state.extra! as RideSelectionRouteExtra,
            state.uri.queryParameters,
          );
          return const Scaffold(body: Text('Ride Selection Screen'));
        },
      ),
      GoRoute(
        path: const TrackDriverRoute().location,
        builder: (_, state) {
          final extra = state.extra as TrackDriverRouteExtra?;
          onTrackDriverOpened?.call(extra?.rideId ?? extra?.snapshot?.id);
          return const Scaffold(body: Text('Track Driver Screen'));
        },
      ),
      GoRoute(
        path: ChatRoutes.fullDriverChatPath,
        builder: (_, _) => const Scaffold(body: Text('Chat Screen')),
      ),
      StatefulShellRoute(
        builder: (context, state, navigationShell) => ShellLayout(
          inboxCubit: inboxCubit,
          bookingBloc: bookingBloc,
          bookingDraftCubit: bookingDraftCubit,
          bookingStates:
              bookingBloc?.stream ?? const Stream<BookingState>.empty(),
          realtimeClient: realtimeClient,
          lifecycleCoordinator: lifecycleCoordinator,
          navigationCoordinator: navigationCoordinator,
          navigationShell: navigationShell,
        ),
        navigatorContainerBuilder: (context, navigationShell, children) =>
            BlocBuilder<SessionBloc, SessionState>(
              builder: (context, sessionState) => TabBranchContainer(
                navigationShell: navigationShell,
                allowUserNavigation: sessionState.isAuthenticated,
                onNavigationSettled: navigationCoordinator.commit,
                onPagePositionChanged: navigationCoordinator.updatePagePosition,
                children: children,
              ),
            ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: HomeRoutes.home,
                path: HomeRoutes.fullHomePath,
                builder: (_, _) =>
                    homePage ??
                    const ColoredBox(
                      key: ValueKey<String>('home-page'),
                      color: Colors.white,
                    ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: RideHistoryRoutes.rideHistory,
                path: RideHistoryRoutes.fullRideHistoryPath,
                builder: (_, _) =>
                    activityPage ??
                    const ColoredBox(
                      key: ValueKey<String>('activity-page'),
                      color: Colors.white,
                    ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: InboxRoutes.inbox,
                path: InboxRoutes.fullInboxPath,
                builder: (_, _) => const ColoredBox(
                  key: ValueKey<String>('inbox-page'),
                  color: Colors.white,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: ProfileRoutes.account,
                path: ProfileRoutes.fullAccountPath,
                builder: (_, _) => const ColoredBox(
                  key: ValueKey<String>('profile-page'),
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _SessionRepositoryStub implements SessionRepository {
  @override
  Future<Result<Session, Failure>> signOut() async {
    return const Ok(Session.guest());
  }

  @override
  Future<Result<Session, Failure>> clearSession() async {
    return const Ok(Session.guest());
  }

  @override
  Future<Result<Session, Failure>> restoreSession() async {
    return const Ok(Session.authenticated(passengerId: 'passenger-1'));
  }
}

class _MockBookingBloc extends MockBloc<BookingEvent, BookingState>
    implements BookingBloc {}

class _CountingInboxRepositoryStub implements InboxRepository {
  int fetchCount = 0;

  @override
  Future<Result<void, Failure>> markAllPassengerNotificationsAsRead(
    String passengerId,
  ) async => const Ok(null);

  @override
  Future<Result<List<InboxNotification>, Failure>> fetchPassengerNotifications(
    String passengerId,
  ) async {
    fetchCount++;
    return const Ok(<InboxNotification>[]);
  }
}

class _InboxRepositoryStub implements InboxRepository {
  List<InboxNotification> notifications = const [];

  @override
  Future<Result<void, Failure>> markAllPassengerNotificationsAsRead(
    String passengerId,
  ) async => const Ok(null);

  @override
  Future<Result<List<InboxNotification>, Failure>> fetchPassengerNotifications(
    String passengerId,
  ) async {
    return Ok(notifications);
  }
}

class _RealtimeSocketConnectorStub implements RealtimeSocketConnector {
  @override
  Future<RealtimeSocket> connect(
    Uri uri, {
    required Map<String, String> headers,
  }) async => _RealtimeSocketStub();
}

class _RealtimeSocketStub implements RealtimeSocket {
  final _messages = StreamController<Object?>();

  @override
  Stream<Object?> get messages => _messages.stream;

  @override
  Future<void> close() => _messages.close();
}

class _MessageSocketConnector implements RealtimeSocketConnector {
  final _socket = _RealtimeSocketStub();

  void send(Map<String, Object?> event) =>
      _socket._messages.add(jsonEncode(event));

  @override
  Future<RealtimeSocket> connect(
    Uri uri, {
    required Map<String, String> headers,
  }) async => _socket;
}

class _TrackingRealtimeSocketConnector implements RealtimeSocketConnector {
  int connectionCount = 0;
  int closeCount = 0;

  @override
  Future<RealtimeSocket> connect(
    Uri uri, {
    required Map<String, String> headers,
  }) async {
    connectionCount++;
    return _TrackingRealtimeSocket(() => closeCount++);
  }
}

class _TrackingRealtimeSocket(this.onClose) implements RealtimeSocket {
  final void Function() onClose;
  final _messages = StreamController<Object?>();
  bool _closed = false;

  @override
  Stream<Object?> get messages => _messages.stream;

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    onClose();
    await _messages.close();
  }
}
