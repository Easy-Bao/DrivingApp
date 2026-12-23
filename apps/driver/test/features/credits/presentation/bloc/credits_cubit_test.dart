import 'dart:async';

import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/domain/repositories/credits_repository.dart';
import 'package:driver/src/features/credits/presentation/bloc/credits_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class _MockCreditsRepository extends Mock implements CreditsRepository {}

const _summary = CreditSummary(
  balance: 95,
  bookingFee: 5,
  canTakeBookings: true,
);

CreditEntry _entry(int id, {int amount = -5}) => CreditEntry(
  id: id,
  kind: CreditEntryKind.bookingFee,
  amount: amount,
  balanceAfter: 95,
  createdAt: DateTime.utc(2026, 12, 16, 8),
);

void main() {
  late _MockCreditsRepository repository;

  setUp(() {
    repository = _MockCreditsRepository();
    when(repository.fetchSummary).thenAnswer((_) async => const Ok(_summary));
    when(repository.fetchTopUps)
        .thenAnswer((_) async => const Ok(<CreditTopUp>[]));
  });

  test('loads the balance with the first page of history', () async {
    when(repository.fetchEntries).thenAnswer(
      (_) async => Ok(CreditEntryPage(entries: [_entry(3)], nextBefore: 3)),
    );
    final cubit = CreditsCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.summary, _summary);
    expect(cubit.state.entries, [_entry(3)]);
    expect(cubit.state.hasMore, isTrue);
    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.errorMessage, isNull);
  });

  test('appends older history and stops at the last page', () async {
    when(repository.fetchEntries).thenAnswer(
      (_) async => Ok(CreditEntryPage(entries: [_entry(3)], nextBefore: 3)),
    );
    when(() => repository.fetchEntries(before: 3)).thenAnswer(
      (_) async => Ok(CreditEntryPage(entries: [_entry(1, amount: 100)])),
    );
    final cubit = CreditsCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.load();
    await cubit.loadMore();
    await cubit.loadMore();

    expect(cubit.state.entries.map((entry) => entry.id), [3, 1]);
    expect(cubit.state.hasMore, isFalse);
    verify(() => repository.fetchEntries(before: 3)).called(1);
  });

  test('older history can load after a refresh fails midway', () async {
    final olderPage = Completer<Result<CreditEntryPage, Failure>>();
    var refreshes = 0;
    when(repository.fetchEntries).thenAnswer(
      (_) async => ++refreshes == 1
          ? Ok(CreditEntryPage(entries: [_entry(3)], nextBefore: 3))
          : const Err(NetworkFailure('No connection')),
    );
    when(() => repository.fetchEntries(before: 3))
        .thenAnswer((_) => olderPage.future);
    final cubit = CreditsCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();

    final loadingMore = cubit.loadMore();
    await cubit.load();
    olderPage.complete(const Ok(CreditEntryPage(entries: [])));
    await loadingMore;

    expect(cubit.state.isLoadingMore, isFalse);
    expect(cubit.state.hasMore, isTrue);
  });

  test('shows the failure when credits cannot load', () async {
    const failure = ServerFailure(
      'Credits are unavailable right now. Try again.',
    );
    when(repository.fetchEntries).thenAnswer((_) async => const Err(failure));
    final cubit = CreditsCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.summary, isNull);
    expect(cubit.state.errorMessage, ErrorHandler.getErrorMessage(failure));
  });

  test('keeps balance and history when recent top ups fail to load', () async {
    const failure = ServerFailure(
      'Credits are unavailable right now. Try again.',
    );
    when(repository.fetchEntries)
        .thenAnswer((_) async => Ok(CreditEntryPage(entries: [_entry(3)])));
    when(repository.fetchTopUps).thenAnswer((_) async => const Err(failure));
    final cubit = CreditsCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.summary, _summary);
    expect(cubit.state.entries, [_entry(3)]);
    expect(cubit.state.errorMessage, ErrorHandler.getErrorMessage(failure));
  });
}
