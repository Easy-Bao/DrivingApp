import 'package:design_system/design_system.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:driver/src/features/ride_history/presentation/bloc/ride_history_cubit.dart';
import 'package:driver/src/features/ride_history/presentation/bloc/ride_history_state.dart';
import 'package:driver/src/features/ride_history/presentation/pages/ride_history_page.dart';
import 'package:driver/src/features/ride_history/presentation/widgets/ride_history_filter_bar.dart';
import 'package:driver/src/features/ride_history/presentation/widgets/ride_history_trip_row.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:skeletonizer/skeletonizer.dart';

class _MockRideHistoryRepository extends Mock
    implements RideHistoryRepository {}

class _MockSessionService extends Mock implements SessionStore {}

void main() {
  testWidgets('shows a retryable error instead of an empty history state', (
    tester,
  ) async {
    final repository = _MockRideHistoryRepository();
    final sessionService = _MockSessionService();
    when(() => sessionService.readDriverId())
        .thenAnswer((_) async => 'driver-1');
    when(
      () => repository.fetchTripHistory('driver-1', limit: 25, offset: 0),
    ).thenAnswer(
      (_) async =>
          const Err(ServerFailure('backend query details must stay internal')),
    );

    final cubit = TripHistoryCubit(
      repository: repository,
      sessionService: sessionService,
    );
    await cubit.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(value: cubit, child: const TripHistoryPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Couldn’t load trips'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('No trip history found'), findsNothing);
    expect(find.text('backend query details must stay internal'), findsNothing);
    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await cubit.close();
  });

  testWidgets('keeps loaded trips readable during a refresh', (tester) async {
    final repository = _MockRideHistoryRepository();
    final sessionService = _MockSessionService();
    final cubit =
        TripHistoryCubit(repository: repository, sessionService: sessionService)
          ..emit(
            const TripHistoryState(
              isLoading: true,
              trips: [
                {
                  'id': 42,
                  'status': 'completed',
                  'created_at': '2026-08-19T10:00:00Z',
                  'pickup_name': 'Mountain View',
                  'dropoff_name': 'Vista Slope',

                  'fare_amount': 2973,
                  'distance_km': 1.8,
                },
              ],
            ),
          );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(value: cubit, child: const TripHistoryPage()),
      ),
    );
    await tester.pump();

    expect(find.text('Mountain View'), findsOneWidget);
    expect(find.text('Vista Slope'), findsOneWidget);
    expect(find.byType(Skeletonizer), findsNothing);
    expect(tester.takeException(), isNull);

    await cubit.close();
  });

  testWidgets(
    'filters trips inline with gliding indicator and disables platform splashes',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repository = _MockRideHistoryRepository();
      final sessionService = _MockSessionService();
      when(() => sessionService.readDriverId())
          .thenAnswer((_) async => 'driver-1');
      when(
        () => repository.fetchTripHistory(
          'driver-1',
          limit: 25,
          offset: 0,
          status: 'cancelled',
        ),
      ).thenAnswer(
        (_) async => const Ok(
          OffsetPage(
            items: [
              {
                'id': 43,
                'status': 'canceled',
                'created_at': '2026-08-19T11:00:00Z',
                'pickup_name': 'Central Station',
                'dropoff_name': 'Harbor Pier',
                'fare_amount': 1500,
                'distance_km': 1.2,
              },
            ],
            hasMore: false,
            nextOffset: null,
          ),
        ),
      );
      final cubit =
          TripHistoryCubit(
            repository: repository,
            sessionService: sessionService,
          )..emit(
            const TripHistoryState(
              trips: [
                {
                  'id': 42,
                  'status': 'completed',
                  'created_at': '2026-08-19T10:00:00Z',
                  'pickup_name': 'Mountain View',
                  'dropoff_name': 'Vista Slope',
                  'fare_amount': 2973,
                  'distance_km': 1.8,
                },
                {
                  'id': 43,
                  'status': 'canceled',
                  'created_at': '2026-08-19T11:00:00Z',
                  'pickup_name': 'Central Station',
                  'dropoff_name': 'Harbor Pier',
                  'fare_amount': 1500,
                  'distance_km': 1.2,
                },
              ],
            ),
          );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: BlocProvider.value(
            value: cubit,
            child: const TripHistoryPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mountain View'), findsOneWidget);
      expect(find.text('Central Station'), findsOneWidget);

      final cancelledTab = tester.widget<InkWell>(
        find.byKey(const ValueKey<String>('driver-trips-filter-cancelled')),
      );
      expect(cancelledTab.enableFeedback, isFalse);
      expect(cancelledTab.splashFactory, NoSplash.splashFactory);

      await tester.tap(
        find.byKey(const ValueKey<String>('driver-trips-filter-cancelled')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mountain View'), findsNothing);
      expect(find.text('Central Station'), findsOneWidget);

      final rowInkWell = tester.widget<InkWell>(
        find.byKey(const ValueKey<String>('driver-trip-row-43')),
      );
      expect(rowInkWell.enableFeedback, isFalse);
      expect(rowInkWell.splashFactory, NoSplash.splashFactory);
      expect(tester.takeException(), isNull);

      await cubit.close();
    },
  );

  testWidgets('says the driver is offline instead of showing no trips', (
    tester,
  ) async {
    final cubit = TripHistoryCubit(
      repository: _MockRideHistoryRepository(),
      sessionService: _MockSessionService(),
    )..emit(const TripHistoryState(errorMessage: 'No connection.'));
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AppNetworkStatusScope(
          isUnavailable: true,
          child: BlocProvider.value(
            value: cubit,
            child: const TripHistoryPage(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('You are offline'), findsOneWidget);
    expect(find.text('No trips yet'), findsNothing);
  });

  testWidgets('keeps load more reachable when a filtered page is empty', (
    tester,
  ) async {
    final cubit =
        TripHistoryCubit(
          repository: _MockRideHistoryRepository(),
          sessionService: _MockSessionService(),
        )..emit(
          const TripHistoryState(
            filter: DriverTripHistoryFilter.cancelled,
            hasMore: true,
            nextOffset: 25,
            trips: [
              {
                'id': 1,
                'status': 'completed',
                'created_at': '2026-08-19T10:00:00Z',
              },
            ],
          ),
        );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(value: cubit, child: const TripHistoryPage()),
      ),
    );
    await tester.pump();

    expect(find.text('No cancelled trips'), findsNothing);
    expect(find.byType(TripHistoryLoadMoreFooter), findsOneWidget);
  });

  testWidgets(
    'keeps trip history free of search and inline booking references',
    (tester) async {
      final cubit =
          TripHistoryCubit(
            repository: _MockRideHistoryRepository(),
            sessionService: _MockSessionService(),
          )..emit(
            const TripHistoryState(
              trips: [
                {
                  'id': 7,
                  'booking_reference': 'ER-2026-0007',
                  'status': 'completed',
                  'created_at': '2026-08-19T10:00:00Z',
                  'pickup_name': 'Airport Terminal 3',
                  'dropoff_name': 'Harbor Pier',
                  'fare_amount': 2500,
                  'distance_km': 2.1,
                },
              ],
            ),
          );
      addTearDown(cubit.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: BlocProvider.value(
            value: cubit,
            child: const TripHistoryPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('driver-trips-search')),
        findsNothing,
      );
      expect(find.byType(TripReference), findsNothing);
      expect(find.text('Airport Terminal 3'), findsOneWidget);
      expect(find.text('Harbor Pier'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows filter-specific empty state and resets to all trips', (
    tester,
  ) async {
    final repository = _MockRideHistoryRepository();
    final sessionService = _MockSessionService();
    when(() => sessionService.readDriverId())
        .thenAnswer((_) async => 'driver-1');
    when(() => repository.fetchTripHistory('driver-1', limit: 25, offset: 0))
        .thenAnswer(
          (_) async => const Ok(
            OffsetPage(
              items: [
                {
                  'id': 1,
                  'status': 'completed',
                  'created_at': '2026-08-19T10:00:00Z',
                  'pickup_name': 'City Plaza',
                  'dropoff_name': 'Harbor Pier',
                },
              ],
              hasMore: false,
              nextOffset: null,
            ),
          ),
        );
    final cubit = TripHistoryCubit(
      repository: repository,
      sessionService: sessionService,
    )..emit(const TripHistoryState(filter: DriverTripHistoryFilter.cancelled));
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(value: cubit, child: const TripHistoryPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No cancelled trips'), findsOneWidget);
    expect(find.text('Cancelled trips will appear here.'), findsOneWidget);
    await tester.tap(find.text('Show all trips'));
    await tester.pumpAndSettle();

    expect(cubit.state.filter, DriverTripHistoryFilter.all);
    expect(find.text('City Plaza'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('builds only the visible trips of a busy day', (tester) async {
    final cubit =
        TripHistoryCubit(
          repository: _MockRideHistoryRepository(),
          sessionService: _MockSessionService(),
        )..emit(
          TripHistoryState(
            trips: [
              for (var id = 1; id <= 60; id++)
                {
                  'id': id,
                  'status': 'completed',
                  'created_at': '2026-08-19T10:00:00Z',
                  'pickup_name': 'Pickup $id',
                  'dropoff_name': 'Dropoff $id',
                  'fare_amount': 2000,
                  'distance_km': 1.2,
                },
            ],
          ),
        );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(value: cubit, child: const TripHistoryPage()),
      ),
    );
    await tester.pumpAndSettle();

    final builtRows = tester
        .widgetList(find.byType(TripHistoryRow, skipOffstage: false))
        .length;
    expect(builtRows, greaterThan(0));
    expect(builtRows, lessThan(30));
  });

  testWidgets('reloads trips when the trips tab is opened again', (
    tester,
  ) async {
    final repository = _MockRideHistoryRepository();
    final sessionService = _MockSessionService();
    final tabs = TabNavigationCoordinator()..initialize(1);
    addTearDown(tabs.dispose);
    when(() => sessionService.readDriverId())
        .thenAnswer((_) async => 'driver-1');
    var calls = 0;
    when(() => repository.fetchTripHistory('driver-1', limit: 25, offset: 0))
        .thenAnswer((_) async {
          calls++;
          return Ok(
            OffsetPage<Map<String, dynamic>>(
              items: [
                if (calls > 1)
                  const {
                    'id': 7,
                    'status': 'cancelled',
                    'created_at': '2026-12-19T08:46:58Z',
                    'pickup_name': 'Cancelled Pickup',
                    'dropoff_name': 'Cancelled Dropoff',
                    'fare_amount': 4000,
                  },
              ],
              hasMore: false,
              nextOffset: null,
            ),
          );
        });

    final cubit = TripHistoryCubit(
      repository: repository,
      sessionService: sessionService,
    );
    addTearDown(cubit.close);
    await cubit.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: TripHistoryPage(tabNavigation: tabs),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cancelled Pickup'), findsNothing);

    tabs.commit(0);
    await tester.pumpAndSettle();
    expect(calls, 1);

    tabs.commit(1);
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Cancelled Pickup'), findsOneWidget);
  });
}
