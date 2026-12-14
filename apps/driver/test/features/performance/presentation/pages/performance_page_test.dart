import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/performance/domain/entities/performance_stats.dart';
import 'package:driver/src/features/performance/domain/repositories/performance_repository.dart';
import 'package:driver/src/features/performance/presentation/bloc/performance_cubit.dart';
import 'package:driver/src/features/performance/presentation/pages/performance_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockPerformanceRepository extends Mock
    implements PerformanceRepository {}

class _MockSessionService extends Mock implements SessionStore {}

void main() {
  testWidgets('shows balanced driver performance metrics at compact width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _MockPerformanceRepository();
    final sessionService = _MockSessionService();
    when(() => sessionService.readDriverId())
        .thenAnswer((_) async => 'driver-1');
    when(() => repository.fetchStats('driver-1')).thenAnswer(
      (_) async => const Ok(
        PerformanceStats(
          todayEarningsAmount: 1245050,
          todayCompletedTrips: 18,
          totalTrips: 20,
          completedTrips: 18,
          totalEarningsAmount: 1245050,
          averageRating: 4.8,
          standing: DriverStanding(
            settledTrips: 20,
            driverFaultCancellations: 1,
            passengerFaultCancellations: 1,
            completionRatePercent: 90,
          ),
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider<PerformanceCubit>(
          create: (_) {
            final cubit = PerformanceCubit(
              repository: repository,
              sessionService: sessionService,
            );
            unawaited(cubit.load());
            return cubit;
          },
          child: PerformancePage(onBack: () {}, onRefresh: () async {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Performance'), findsOneWidget);
    expect(find.text('4.8'), findsOneWidget);
    expect(find.text('Your average rating'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('90%'), findsOneWidget);
    expect(find.text('You cancelled'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Lifetime earnings'), findsNothing);
    expect(find.text('Ratings'), findsNothing);
    expect(find.textContaining('being reviewed'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('keeps real rating details usable with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _MockPerformanceRepository();
    final sessionService = _MockSessionService();
    when(() => sessionService.readDriverId())
        .thenAnswer((_) async => 'driver-1');
    when(() => repository.fetchStats('driver-1')).thenAnswer(
      (_) async => const Ok(
        PerformanceStats(
          todayEarningsAmount: 10000,
          todayCompletedTrips: 1,
          totalTrips: 2,
          completedTrips: 1,
          totalEarningsAmount: 10000,
          averageRating: 5,
          ratingDistribution: [0, 0, 0, 0, 1],
          standing: DriverStanding(
            settledTrips: 2,
            completionRatePercent: 50,
            pendingReviewCancellations: 1,
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: BlocProvider(
          create: (_) {
            final cubit = PerformanceCubit(
              repository: repository,
              sessionService: sessionService,
            );
            unawaited(cubit.load());
            return cubit;
          },
          child: PerformancePage(onBack: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('From 1 rating'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('1 cancellation is being reviewed.'),
      200,
    );
    await tester.scrollUntilVisible(find.bySemanticsLabel('5 stars: 1'), 200);
    expect(find.text('Ratings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'does not render a duplicate progress bar while refreshing stats',
    (tester) async {
      final repository = _MockPerformanceRepository();
      final sessionService = _MockSessionService();
      final refreshCompleter = Completer<Result<PerformanceStats, Failure>>();
      var calls = 0;
      when(() => sessionService.readDriverId())
          .thenAnswer((_) async => 'driver-1');
      when(() => repository.fetchStats('driver-1')).thenAnswer((_) {
        calls++;
        if (calls == 1) {
          return Future.value(
            const Ok(
              PerformanceStats(
                todayEarningsAmount: 10000,
                todayCompletedTrips: 1,
                totalTrips: 2,
                completedTrips: 2,
                totalEarningsAmount: 20000,
                averageRating: 4.9,
                standing: DriverStanding(
                  settledTrips: 2,
                  completionRatePercent: 100,
                ),
              ),
            ),
          );
        }
        return refreshCompleter.future;
      });

      final cubit = PerformanceCubit(
        repository: repository,
        sessionService: sessionService,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: BlocProvider<PerformanceCubit>.value(
            value: cubit,
            child: PerformancePage(onBack: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      unawaited(cubit.load());
      await tester.pump();
      expect(
        find.byWidgetPredicate(
          (widget) => widget is LinearProgressIndicator && widget.value == null,
        ),
        findsNothing,
      );

      refreshCompleter.complete(
        const Ok(
          PerformanceStats(
            todayEarningsAmount: 10000,
            todayCompletedTrips: 1,
            totalTrips: 2,
            completedTrips: 2,
            totalEarningsAmount: 20000,
            averageRating: 4.9,
            standing: DriverStanding(
              settledTrips: 2,
              completionRatePercent: 100,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    },
  );
}
