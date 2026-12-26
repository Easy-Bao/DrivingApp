import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:driver/src/features/credits/data/datasources/credits_remote_data_source.dart';
import 'package:driver/src/features/credits/data/repositories/credits_repository_impl.dart';
import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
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

  test('names cancellation entries', () {
    expect(
      CreditEntryKind.fromWire('cancellation_penalty'),
      CreditEntryKind.cancellationPenalty,
    );
    expect(
      CreditEntryKind.fromWire('booking_fee_refund'),
      CreditEntryKind.bookingFeeRefund,
    );
    expect(
      CreditEntryKind.fromWire('cancellation_penalty_refund'),
      CreditEntryKind.penaltyRefund,
    );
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

  DioException httpFailure(int statusCode, {Object? data}) => DioException(
    requestOptions: RequestOptions(path: '/api/v1/drivers/me/credits/top-ups'),
    response: Response<Object?>(
      requestOptions: RequestOptions(
        path: '/api/v1/drivers/me/credits/top-ups',
      ),
      statusCode: statusCode,
      data: data,
    ),
  );

  test('reads a submitted top up with its tracking ID', () async {
    final proof = Uint8List.fromList([0xff, 0xd8, 0xff]);
    when(
      () => dataSource.requestTopUp(
        amount: 200,
        payerReference: 'BDO-778',
        proof: proof,
        proofContentType: 'image/jpeg',
        idempotencyKey: 'top-up-draft-1',
      ),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'id': 4,
        'reference': 'TU-ABCD2345',
        'amount': 200,
        'price_amount': 16800,
        'payment_method': 'bank_qr',
        'status': 'pending',
        'rejection_reason': '',
        'created_at': '2026-12-16T08:30:00Z',
      },
    );

    final result = await repository.requestTopUp(
      amount: 200,
      payerReference: '  BDO-778 ',
      proof: proof,
      proofContentType: 'image/jpeg',
      idempotencyKey: 'top-up-draft-1',
    );

    final topUp = _valueOf(result);
    expect(topUp?.reference, 'TU-ABCD2345');
    expect(topUp?.status, CreditTopUpStatus.pending);
  });

  for (final (status, message) in [
    (409, 'Wait for your pending top ups to be reviewed.'),
    (404, 'Top ups are not available yet. Try again later.'),
    (415, 'Choose a JPEG or PNG screenshot.'),
    (400, 'Check the amount, reference number and screenshot, then try again.'),
    (422, 'Check the amount, reference number and screenshot, then try again.'),
  ]) {
    test('explains a refused top up with status $status', () async {
      when(
        () => dataSource.requestTopUp(
          amount: 200,
          payerReference: '',
          proof: Uint8List(1),
          proofContentType: 'image/png',
          idempotencyKey: 'top-up-draft-1',
        ),
      ).thenThrow(
        httpFailure(
          status,
          data: const {'message': 'multipart: NextPart: EOF'},
        ),
      );

      final result = await repository.requestTopUp(
        amount: 200,
        payerReference: '',
        proof: Uint8List(1),
        proofContentType: 'image/png',
        idempotencyKey: 'top-up-draft-1',
      );

      expect(_failureOf(result)?.message, message);
    });
  }

  test('asks to wait while the same top up is still being sent', () async {
    final options = RequestOptions(path: '/api/v1/drivers/me/credits/top-ups');
    when(
      () => dataSource.requestTopUp(
        amount: 200,
        payerReference: '',
        proof: Uint8List(1),
        proofContentType: 'image/png',
        idempotencyKey: 'top-up-draft-1',
      ),
    ).thenThrow(
      DioException(
        requestOptions: options,
        response: Response<Object?>(
          requestOptions: options,
          statusCode: 409,
          data: const <String, dynamic>{'code': 'request_in_progress'},
        ),
      ),
    );

    final result = await repository.requestTopUp(
      amount: 200,
      payerReference: '',
      proof: Uint8List(1),
      proofContentType: 'image/png',
      idempotencyKey: 'top-up-draft-1',
    );

    expect(
      _failureOf(result)?.message,
      'Your top up is still being sent. Try again in a moment.',
    );
  });

  test('keeps a known top up problem from the reply', () async {
    when(
      () => dataSource.requestTopUp(
        amount: 200,
        payerReference: 'bad',
        proof: Uint8List(1),
        proofContentType: 'image/png',
        idempotencyKey: 'top-up-draft-1',
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(
          path: '/api/v1/drivers/me/credits/top-ups',
        ),
        response: Response<Object?>(
          requestOptions: RequestOptions(
            path: '/api/v1/drivers/me/credits/top-ups',
          ),
          statusCode: 422,
          data: const <String, dynamic>{
            'message': 'Check the reference number and try again.',
          },
        ),
      ),
    );

    final result = await repository.requestTopUp(
      amount: 200,
      payerReference: 'bad',
      proof: Uint8List(1),
      proofContentType: 'image/png',
      idempotencyKey: 'top-up-draft-1',
    );

    expect(
      _failureOf(result)?.message,
      'Check the reference number and try again.',
    );
  });

  test('says when top ups are not set up yet', () async {
    when(dataSource.fetchPaymentDetails).thenThrow(httpFailure(404));

    final result = await repository.fetchPaymentDetails();

    expect(
      _failureOf(result)?.message,
      'Top ups are not available yet. Try again later.',
    );
  });

  test('reads approved top ups in the credit history', () async {
    when(() => dataSource.fetchEntries(before: null)).thenAnswer(
      (_) async => <String, dynamic>{
        'items': [
          {
            'id': 50,
            'kind': 'top_up',
            'amount': 200,
            'balance_after': 295,
            'top_up_reference': 'TU-ABCD2345',
            'created_at': '2026-12-16T09:00:00Z',
          },
        ],
        'next_before': null,
      },
    );

    final page = _valueOf(await repository.fetchEntries());

    expect(page?.entries.single.kind, CreditEntryKind.topUp);
    expect(page?.entries.single.topUpReference, 'TU-ABCD2345');
  });
}
