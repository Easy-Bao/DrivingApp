import 'package:dio/dio.dart';
import 'package:driver/src/features/credits/data/datasources/credits_remote_data_source.dart';
import 'package:driver/src/features/credits/data/repositories/credits_repository_impl.dart';
import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class _MockCreditsRemoteDataSource extends Mock
    implements CreditsRemoteDataSource {}

T? _valueOf<T>(Result<T, Failure> result) => switch (result) {
  Ok(:final value) => value,
  Err() => null,
};

Failure? _failureOf<T>(Result<T, Failure> result) => switch (result) {
  Ok() => null,
  Err(:final failure) => failure,
};

void main() {
  late _MockCreditsRemoteDataSource dataSource;
  late CreditsRepositoryImpl repository;

  setUp(() {
    dataSource = _MockCreditsRemoteDataSource();
    repository = CreditsRepositoryImpl(dataSource: dataSource);
  });

  test('reads the credit balance and booking fee', () async {
    when(dataSource.fetchSummary).thenAnswer(
      (_) async => <String, dynamic>{
        'balance': 23,
        'booking_fee': 5,
        'can_take_bookings': true,
      },
    );

    final result = await repository.fetchSummary();

    expect(
      result,
      const Ok<CreditSummary, Failure>(
        CreditSummary(balance: 23, bookingFee: 5, canTakeBookings: true),
      ),
    );
    expect(_valueOf(result)?.bookingsLeft, 4);
  });

  test('reads a page of credit history with its cursor', () async {
    when(() => dataSource.fetchEntries(before: 40)).thenAnswer(
      (_) async => <String, dynamic>{
        'items': [
          {
            'id': 39,
            'kind': 'booking_fee',
            'amount': -5,
            'balance_after': 95,
            'ride_id': 'ride-1',
            'booking_reference': 'RIDE-7Q2M',
            'created_at': '2026-12-16T08:30:00Z',
          },
          {
            'id': 12,
            'kind': 'welcome',
            'amount': 100,
            'balance_after': 100,
            'created_at': '2026-12-15T08:00:00Z',
          },
        ],
        'next_before': 12,
      },
    );

    final result = await repository.fetchEntries(before: 40);

    final page = _valueOf(result);
    expect(page, isNotNull);
    expect(page!.nextBefore, 12);
    expect(page.entries.map((entry) => entry.kind), [
      CreditEntryKind.bookingFee,
      CreditEntryKind.welcome,
    ]);
    expect(page.entries.first.amount, -5);
    expect(page.entries.first.bookingReference, 'RIDE-7Q2M');
    expect(page.entries.last.bookingReference, isEmpty);
  });

  test('labels unknown entry kinds as adjustments', () {
    expect(CreditEntryKind.fromWire('future_kind'), CreditEntryKind.other);
    expect(CreditEntryKind.fromWire(''), CreditEntryKind.other);
  });

  test('rejects history without an items list', () async {
    when(dataSource.fetchEntries)
        .thenAnswer((_) async => <String, dynamic>{'next_before': null});

    final result = await repository.fetchEntries();

    expect(result.isErr, isTrue);
    expect(
      _failureOf(result)?.message,
      'Unable to load your credits. Try again.',
    );
  });

  test('asks the driver to sign in again when the session ends', () async {
    when(dataSource.fetchSummary).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/drivers/me/credits'),
        response: Response<Object?>(
          requestOptions: RequestOptions(path: '/api/v1/drivers/me/credits'),
          statusCode: 401,
        ),
      ),
    );

    final result = await repository.fetchSummary();

    expect(
      _failureOf(result)?.message,
      'Your session has expired. Sign in again.',
    );
  });
}
