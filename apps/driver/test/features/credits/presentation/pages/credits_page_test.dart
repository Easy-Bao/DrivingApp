import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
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
  CreditsRepository repository,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.main,
      home: BlocProvider<CreditsCubit>(
        create: (_) {
          final cubit = CreditsCubit(repository: repository);
          unawaited(cubit.load());
          return cubit;
        },
        child: CreditsPage(onBack: () {}),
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
    expect(find.text('Welcome credits'), findsOneWidget);
    expect(find.text('+100'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('asks for a top up when credits run out', (tester) async {
    final repository = _MockCreditsRepository();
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
    expect(find.text('No credit activity yet.'), findsOneWidget);
  });
}
