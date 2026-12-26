import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/auth/domain/entities/session.dart';
import 'package:passenger/src/features/auth/domain/repositories/session_repository.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/ride_history/domain/entities/ride_history_overview.dart';
import 'package:passenger/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_history/ride_history_bloc.dart';
import 'package:passenger/src/features/ride_history/presentation/pages/ride_history_page.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

void main() {
  testWidgets('guest activity explains trips without loading private history', (
    tester,
  ) async {
    final session = SessionBloc(
      sessionRepository: _AuthenticatedSessionRepository(),
    );
    session.add(const SessionGuestRequested());
    await tester.pump();
    final repository = _RecoveringRideHistoryRepository();
    addTearDown(session.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<SessionBloc>.value(value: session),
            BlocProvider<RideHistoryBloc>(
              create: (_) => RideHistoryBloc(repository: repository),
            ),
          ],
          child: const RideHistoryPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your trips, in one place'), findsOneWidget);
    expect(
      find.text(
        'Sign in or create an account to view your trips and receipts.',
      ),
      findsOneWidget,
    );
    expect(repository.overviewCalls, 0);
    final title = find.text('Your trips, in one place');
    final position = tester.getTopLeft(title);
    final drag = await tester.startGesture(tester.getCenter(title));
    await drag.moveBy(const Offset(0, 120));
    await tester.pump();
    expect(tester.getTopLeft(title), position);
    await drag.moveBy(const Offset(0, -300));
    await tester.pump();
    expect(tester.getTopLeft(title), position);
    await drag.up();
    await tester.pumpAndSettle();
    expect(repository.overviewCalls, 0);
  });

  testWidgets(
    'shows a friendly activity fallback and refreshes automatically',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _AuthenticatedSessionRepository(),
      );
      final repository = _RecoveringRideHistoryRepository();
      addTearDown(sessionBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: AppNetworkStatusScope(
            isUnavailable: false,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<SessionBloc>.value(value: sessionBloc),
                BlocProvider<RideHistoryBloc>(
                  create: (_) => RideHistoryBloc(repository: repository),
                ),
              ],
              child: const RideHistoryPage(),
            ),
          ),
        ),
      );

      sessionBloc.add(const SessionStarted());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(
        find.text('Something went wrong. Try again in a moment.'),
        findsOneWidget,
      );
      expect(find.text('Unable to load activity'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(repository.overviewCalls, 1);

      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();

      expect(repository.overviewCalls, 2);
      expect(find.text('No rides yet'), findsOneWidget);
      expect(
        find.text('Something went wrong. Try again in a moment.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'suppresses page status banner when network scope is unavailable to avoid overlapping banners',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _AuthenticatedSessionRepository(),
      );
      final repository = _RecoveringRideHistoryRepository();
      addTearDown(sessionBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: AppNetworkStatusScope(
            isUnavailable: true,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<SessionBloc>.value(value: sessionBloc),
                BlocProvider<RideHistoryBloc>(
                  create: (_) => RideHistoryBloc(repository: repository),
                ),
              ],
              child: const RideHistoryPage(),
            ),
          ),
        ),
      );

      sessionBloc.add(const SessionStarted());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Server error: Activity is unavailable. Checking again automatically.',
        ),
        findsNothing,
      );
      expect(find.text('Unable to load activity'), findsOneWidget);
    },
  );

  testWidgets(
    'loads the empty state when authentication resolves after the page mounts',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _AuthenticatedSessionRepository(),
      );
      addTearDown(sessionBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<SessionBloc>.value(value: sessionBloc),
              BlocProvider<RideHistoryBloc>(
                create: (_) =>
                    RideHistoryBloc(repository: _EmptyRideHistoryRepository()),
              ),
            ],
            child: const RideHistoryPage(),
          ),
        ),
      );

      expect(find.text('No rides yet'), findsNothing);

      sessionBloc.add(const SessionStarted());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('No rides yet'), findsOneWidget);
      expect(
        find.text('Your completed and cancelled rides will appear here.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('uses a skeleton before the first result', (tester) async {
    final sessionBloc = SessionBloc(
      sessionRepository: _AuthenticatedSessionRepository(),
    );
    final repository = _PendingRideHistoryRepository();
    addTearDown(sessionBloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<SessionBloc>.value(value: sessionBloc),
            BlocProvider<RideHistoryBloc>(
              create: (_) => RideHistoryBloc(repository: repository),
            ),
          ],
          child: const RideHistoryPage(),
        ),
      ),
    );

    sessionBloc.add(const SessionStarted());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.byKey(const ValueKey<String>('activity-loading-skeleton')),
      findsOneWidget,
    );
    expect(find.text('Loading your activity'), findsOneWidget);

    repository.complete();
    await tester.pumpAndSettle();
    expect(find.text('No rides yet'), findsOneWidget);
  });

  testWidgets(
    'switches categories without showing a loading spinner when all rides are already loaded',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _AuthenticatedSessionRepository(),
      );
      final repository = _TabSwitchingRideHistoryRepository();
      addTearDown(sessionBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: AppNetworkStatusScope(
            isUnavailable: false,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<SessionBloc>.value(value: sessionBloc),
                BlocProvider<RideHistoryBloc>(
                  create: (_) => RideHistoryBloc(repository: repository),
                ),
              ],
              child: const RideHistoryPage(),
            ),
          ),
        ),
      );

      sessionBloc.add(const SessionStarted());
      await tester.pumpAndSettle();

      expect(find.text('City Mall'), findsOneWidget);
      expect(find.text('Harbor Pier'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey<String>('activity-filter-completed')),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('City Mall'), findsOneWidget);
      expect(find.text('Harbor Pier'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey<String>('activity-filter-cancelled')),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('City Mall'), findsNothing);
      expect(find.text('Harbor Pier'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('activity-filter-all')),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('No rides yet'), findsNothing);
      expect(find.text('City Mall'), findsOneWidget);
      expect(find.text('Harbor Pier'), findsOneWidget);
      expect(repository.filterCalls, 0);
    },
  );

  testWidgets(
    'keeps the activity list mounted with a centered loader only for an uncached server category and reuses it on return',
    (tester) async {
      final sessionBloc = SessionBloc(
        sessionRepository: _AuthenticatedSessionRepository(),
      );
      final completedCompleter =
          Completer<Result<OffsetPage<RideHistory>, Failure>>();
      final repository = _TabSwitchingRideHistoryRepository(
        overviewHasMore: true,
        pendingCompletedTab: completedCompleter,
      );
      addTearDown(sessionBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: AppNetworkStatusScope(
            isUnavailable: false,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<SessionBloc>.value(value: sessionBloc),
                BlocProvider<RideHistoryBloc>(
                  create: (_) => RideHistoryBloc(repository: repository),
                ),
              ],
              child: const RideHistoryPage(),
            ),
          ),
        ),
      );

      sessionBloc.add(const SessionStarted());
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('activity-filter-completed')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('No rides yet'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('passenger-activity-history')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('activity-filter-loading')),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);

      completedCompleter.complete(
        Ok(
          OffsetPage<RideHistory>(
            items: repository.allRides
                .where((r) => r.status == 'completed')
                .toList(),
            hasMore: false,
            nextOffset: null,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('City Mall'), findsOneWidget);
      expect(find.text('Harbor Pier'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey<String>('activity-filter-all')),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('No rides yet'), findsNothing);
      expect(find.text('City Mall'), findsOneWidget);
      expect(find.text('Harbor Pier'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('activity-filter-completed')),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('City Mall'), findsOneWidget);
      expect(find.text('Harbor Pier'), findsNothing);
      expect(repository.filterCalls, 1);
    },
  );
  testWidgets('reloads activity when the activity tab is opened again', (
    tester,
  ) async {
    final sessionBloc = SessionBloc(
      sessionRepository: _AuthenticatedSessionRepository(),
    );
    final repository = _GrowingRideHistoryRepository();
    final tabs = TabNavigationCoordinator()..initialize(1);
    addTearDown(sessionBloc.close);
    addTearDown(tabs.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AppNetworkStatusScope(
          isUnavailable: false,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<SessionBloc>.value(value: sessionBloc),
              BlocProvider<RideHistoryBloc>(
                create: (_) => RideHistoryBloc(repository: repository),
              ),
            ],
            child: RideHistoryPage(tabNavigation: tabs),
          ),
        ),
      ),
    );
    sessionBloc.add(const SessionStarted());
    await tester.pumpAndSettle();
    expect(repository.overviewCalls, 1);
    expect(find.text('Cancelled Dropoff'), findsNothing);

    tabs.commit(0);
    await tester.pumpAndSettle();
    expect(repository.overviewCalls, 1);

    tabs.commit(1);
    await tester.pumpAndSettle();

    expect(repository.overviewCalls, 2);
    expect(find.text('Cancelled Dropoff'), findsOneWidget);
  });
}

final class _GrowingRideHistoryRepository implements RideHistoryRepository {
  int overviewCalls = 0;

  @override
  Future<Result<RideHistoryOverview, Failure>> fetchRideHistoryOverview(
    String passengerId, {
    int limit = 25,
  }) async {
    overviewCalls++;
    return Ok(
      RideHistoryOverview(
        rides: OffsetPage<RideHistory>(
          items: [
            if (overviewCalls > 1)
              const RideHistory(
                id: 'ride-cancelled',
                pickup: 'Cancelled Pickup',
                destination: 'Cancelled Dropoff',
                pickupLat: 0,
                pickupLng: 0,
                destLat: 0,
                destLng: 0,
                date: 'Dec 19, 4:46 PM',
                price: '₱40',
                status: 'cancelled',
                driverId: 'driver-1',
                driverName: 'Driver One',
                vehiclePlate: 'ABC 123',
                vehicleType: 'Sedan',
              ),
          ],
          hasMore: false,
          nextOffset: null,
        ),
        weeklyFareAmount: 0,
        weeklyRideCount: 0,
      ),
    );
  }

  @override
  Future<Result<OffsetPage<RideHistory>, Failure>> fetchRideHistory(
    String passengerId, {
    int limit = 25,
    int offset = 0,
    String? cursor,
    String? status,
  }) async => const Ok(
    OffsetPage<RideHistory>(items: [], hasMore: false, nextOffset: null),
  );
}

final class _AuthenticatedSessionRepository implements SessionRepository {
  @override
  Future<Result<Session, Failure>> signOut() async {
    return const Ok(Session.guest());
  }

  @override
  Future<Result<Session, Failure>> restoreSession() async {
    return const Ok(Session.authenticated(passengerId: 'passenger-1'));
  }

  @override
  Future<Result<Session, Failure>> clearSession() async {
    return const Ok(Session.guest());
  }
}

final class _EmptyRideHistoryRepository implements RideHistoryRepository {
  @override
  Future<Result<RideHistoryOverview, Failure>> fetchRideHistoryOverview(
    String passengerId, {
    int limit = 25,
  }) async {
    return const Ok(
      RideHistoryOverview(
        rides: OffsetPage<RideHistory>(
          items: [],
          hasMore: false,
          nextOffset: null,
        ),
        weeklyFareAmount: 0,
        weeklyRideCount: 0,
      ),
    );
  }

  @override
  Future<Result<OffsetPage<RideHistory>, Failure>> fetchRideHistory(
    String passengerId, {
    int limit = 25,
    int offset = 0,
    String? cursor,
    String? status,
  }) async {
    return const Ok(
      OffsetPage<RideHistory>(items: [], hasMore: false, nextOffset: null),
    );
  }
}

final class _PendingRideHistoryRepository implements RideHistoryRepository {
  final completer = Completer<Result<RideHistoryOverview, Failure>>();

  void complete() {
    completer.complete(
      const Ok(
        RideHistoryOverview(
          rides: OffsetPage<RideHistory>(
            items: [],
            hasMore: false,
            nextOffset: null,
          ),
          weeklyFareAmount: 0,
          weeklyRideCount: 0,
        ),
      ),
    );
  }

  @override
  Future<Result<RideHistoryOverview, Failure>> fetchRideHistoryOverview(
    String passengerId, {
    int limit = 25,
  }) => completer.future;

  @override
  Future<Result<OffsetPage<RideHistory>, Failure>> fetchRideHistory(
    String passengerId, {
    int limit = 25,
    int offset = 0,
    String? cursor,
    String? status,
  }) async => const Ok(
    OffsetPage<RideHistory>(items: [], hasMore: false, nextOffset: null),
  );
}

final class _RecoveringRideHistoryRepository implements RideHistoryRepository {
  int overviewCalls = 0;

  @override
  Future<Result<RideHistoryOverview, Failure>> fetchRideHistoryOverview(
    String passengerId, {
    int limit = 25,
  }) async {
    overviewCalls++;
    if (overviewCalls == 1) {
      return const Err(
        ServerFailure.withStatusCode('Activity is unavailable.', 503),
      );
    }
    return const Ok(
      RideHistoryOverview(
        rides: OffsetPage<RideHistory>(
          items: [],
          hasMore: false,
          nextOffset: null,
        ),
        weeklyFareAmount: 0,
        weeklyRideCount: 0,
      ),
    );
  }

  @override
  Future<Result<OffsetPage<RideHistory>, Failure>> fetchRideHistory(
    String passengerId, {
    int limit = 25,
    int offset = 0,
    String? cursor,
    String? status,
  }) async => const Ok(
    OffsetPage<RideHistory>(items: [], hasMore: false, nextOffset: null),
  );
}

final class _TabSwitchingRideHistoryRepository
    implements RideHistoryRepository {
  _TabSwitchingRideHistoryRepository({
    this.overviewHasMore = false,
    this.pendingCompletedTab,
  });

  final bool overviewHasMore;
  Completer<Result<OffsetPage<RideHistory>, Failure>>? pendingCompletedTab;
  int filterCalls = 0;

  final List<RideHistory> allRides = const [
    RideHistory(
      id: 'ride-completed',
      pickup: 'Main Square',
      destination: 'City Mall',
      pickupLat: 0,
      pickupLng: 0,
      destLat: 0,
      destLng: 0,
      date: 'Aug 22, 2:57 PM',
      price: '₱120',
      status: 'completed',
      driverId: 'driver-1',
      driverName: 'Driver One',
      vehiclePlate: 'ABC 123',
      vehicleType: 'Sedan',
    ),
    RideHistory(
      id: 'ride-cancelled',
      pickup: 'Main Square',
      destination: 'Harbor Pier',
      pickupLat: 0,
      pickupLng: 0,
      destLat: 0,
      destLng: 0,
      date: 'Aug 21, 5:10 PM',
      price: '₱85',
      status: 'cancelled',
      driverId: 'driver-2',
      driverName: 'Driver Two',
      vehiclePlate: 'XYZ 789',
      vehicleType: 'Sedan',
    ),
  ];

  @override
  Future<Result<RideHistoryOverview, Failure>> fetchRideHistoryOverview(
    String passengerId, {
    int limit = 25,
  }) async {
    return Ok(
      RideHistoryOverview(
        rides: OffsetPage<RideHistory>(
          items: allRides,
          hasMore: overviewHasMore,
          nextOffset: null,
          nextCursor: overviewHasMore ? 'cursor-1' : null,
        ),
        weeklyFareAmount: 12000,
        weeklyRideCount: 1,
      ),
    );
  }

  @override
  Future<Result<OffsetPage<RideHistory>, Failure>> fetchRideHistory(
    String passengerId, {
    int limit = 25,
    int offset = 0,
    String? cursor,
    String? status,
  }) {
    filterCalls++;
    if (status == 'completed' && pendingCompletedTab != null) {
      return pendingCompletedTab!.future;
    }
    final items = switch (status) {
      'completed' => allRides.where((r) => r.status == 'completed').toList(),
      'cancelled' => allRides.where((r) => r.status == 'cancelled').toList(),
      _ => allRides,
    };
    return Future.value(
      Ok(
        OffsetPage<RideHistory>(items: items, hasMore: false, nextOffset: null),
      ),
    );
  }
}
