import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/domain/repositories/credits_repository.dart';
import 'package:driver/src/features/credits/presentation/bloc/credits_cubit.dart';
import 'package:driver/src/features/credits/presentation/pages/credits_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCreditsRepository extends Mock implements CreditsRepository {}

Future<void> _pumpPage(
  WidgetTester tester,
  CreditsRepository repository, {
  Future<bool?> Function()? onTopUp,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.main,
      home: BlocProvider<CreditsCubit>(
        create: (_) {
          final cubit = CreditsCubit(repository: repository);
          unawaited(cubit.load());
          return cubit;
        },
        child: CreditsPage(onBack: () {}, onTopUp: onTopUp),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the balance, bookings left and history', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _MockCreditsRepository();
    when(repository.fetchTopUps)
        .thenAnswer((_) async => const Ok(<CreditTopUp>[]));
    when(repository.fetchSummary).thenAnswer(
      (_) async => const Ok(
        CreditSummary(balance: 95, bookingFee: 5, canTakeBookings: true),
      ),
    );
    when(repository.fetchEntries).thenAnswer(
      (_) async => Ok(
        CreditEntryPage(
          entries: [
            CreditEntry(
              id: 2,
              kind: CreditEntryKind.bookingFee,
              amount: -5,
              balanceAfter: 95,
              createdAt: DateTime.utc(2026, 12, 16, 8),
              bookingReference: 'RIDE-7Q2M',
            ),
            CreditEntry(
              id: 1,
              kind: CreditEntryKind.welcome,
              amount: 100,
              balanceAfter: 100,
              createdAt: DateTime.utc(2026, 12, 15, 8),
            ),
          ],
        ),
      ),
    );

    await _pumpPage(tester, repository);

    expect(find.text('Credits'), findsOneWidget);
    expect(find.text('95'), findsOneWidget);
    expect(
      find.text('5 credits per booking · 19 bookings left'),
      findsOneWidget,
    );
    expect(find.text('Booking'), findsOneWidget);
    expect(find.textContaining('Trip RIDE-7Q2M'), findsOneWidget);
    expect(find.text('−5'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Welcome credits'), 80);
    expect(find.text('Welcome credits'), findsOneWidget);
    expect(find.text('+100'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('asks for a top up when credits run out', (tester) async {
    final repository = _MockCreditsRepository();
    when(repository.fetchTopUps)
        .thenAnswer((_) async => const Ok(<CreditTopUp>[]));
    when(repository.fetchSummary).thenAnswer(
      (_) async => const Ok(
        CreditSummary(balance: 3, bookingFee: 5, canTakeBookings: false),
      ),
    );
    when(repository.fetchEntries)
        .thenAnswer((_) async => const Ok(CreditEntryPage(entries: [])));

    await _pumpPage(tester, repository);

    expect(find.text('3'), findsOneWidget);
    expect(find.text('Top up to take bookings'), findsOneWidget);
    expect(find.text('No credit activity yet'), findsOneWidget);
  });

  testWidgets('lists recent top ups and reloads after sending one', (
    tester,
  ) async {
    final repository = _MockCreditsRepository();
    when(repository.fetchSummary).thenAnswer(
      (_) async => const Ok(
        CreditSummary(balance: 3, bookingFee: 5, canTakeBookings: false),
      ),
    );
    when(repository.fetchEntries)
        .thenAnswer((_) async => const Ok(CreditEntryPage(entries: [])));
    when(repository.fetchTopUps).thenAnswer(
      (_) async => Ok([
        CreditTopUp(
          id: 2,
          reference: 'TU-ABCD2345',
          amount: 200,
          priceCentavos: 16800,
          status: CreditTopUpStatus.rejected,
          createdAt: DateTime.utc(2026, 12, 16, 8),
          rejectionReason: 'Amount does not match',
        ),
      ]),
    );

    await _pumpPage(tester, repository, onTopUp: () async => true);

    expect(find.text('TU-ABCD2345'), findsOneWidget);
    expect(find.text('Not approved'), findsOneWidget);
    expect(find.text('Amount does not match'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('driver-credits-top-up')),
    );
    await tester.pumpAndSettle();

    verify(repository.fetchSummary).called(2);
  });

  testWidgets('disables top up button when 3 pending requests are open', (
    tester,
  ) async {
    final repository = _MockCreditsRepository();
    when(repository.fetchSummary).thenAnswer(
      (_) async => const Ok(
        CreditSummary(balance: 15, bookingFee: 5, canTakeBookings: true),
      ),
    );
    when(repository.fetchEntries)
        .thenAnswer((_) async => const Ok(CreditEntryPage(entries: [])));
    when(repository.fetchTopUps).thenAnswer(
      (_) async => Ok([
        for (var i = 1; i <= 3; i++)
          CreditTopUp(
            id: i,
            reference: 'TU-PEND000$i',
            amount: 100,
            priceCentavos: 8400,
            status: CreditTopUpStatus.pending,
            createdAt: DateTime.utc(2026, 12, 16, i),
          ),
      ]),
    );

    await _pumpPage(tester, repository);

    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey<String>('driver-credits-top-up')),
    );
    expect(button.onPressed, isNull);
    expect(
      find.byKey(const ValueKey<String>('driver-credits-pending-limit')),
      findsOneWidget,
    );
  });

  testWidgets('highlights negative balance shortfall and penalty entries', (
    tester,
  ) async {
    final repository = _MockCreditsRepository();
    when(repository.fetchTopUps)
        .thenAnswer((_) async => const Ok(<CreditTopUp>[]));
    when(repository.fetchSummary).thenAnswer(
      (_) async => const Ok(
        CreditSummary(balance: -6, bookingFee: 5, canTakeBookings: false),
      ),
    );
    when(repository.fetchEntries).thenAnswer(
      (_) async => Ok(
        CreditEntryPage(
          entries: [
            CreditEntry(
              id: 8,
              kind: CreditEntryKind.cancellationPenalty,
              amount: -10,
              balanceAfter: -6,
              createdAt: DateTime.utc(2026, 12, 16, 10),
              bookingReference: 'RIDE-9999',
            ),
          ],
        ),
      ),
    );

    await _pumpPage(tester, repository);

    expect(find.text('−6'), findsOneWidget);
    expect(
      find.text(
        'Balance is negative · Top up at least 11 credits to take bookings',
      ),
      findsOneWidget,
    );
    expect(find.text('Cancellation penalty'), findsOneWidget);
    expect(find.text('−10'), findsOneWidget);
    expect(find.text('Balance −6'), findsOneWidget);
  });
}
