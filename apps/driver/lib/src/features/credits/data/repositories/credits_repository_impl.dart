import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:driver/src/features/credits/data/datasources/credits_remote_data_source.dart';
import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/domain/repositories/credits_repository.dart';
import 'package:foundation/foundation.dart';

const _topUpProblems = {
  'Choose an amount from 50 to 5,000 credits.',
  'Check the reference number and try again.',
  'Add a screenshot of your payment.',
};

final class CreditsRepositoryImpl({required this._dataSource})
    implements CreditsRepository {
  static const _loadMessage = 'Unable to load your credits. Try again.';
  static const _unavailableMessage =
      'Credits are unavailable right now. Try again.';

  final CreditsRemoteDataSource _dataSource;

  @override
  Future<Result<CreditSummary, Failure>> fetchSummary() =>
      _guard(() async => parseCreditSummary(await _dataSource.fetchSummary()));

  @override
  Future<Result<CreditEntryPage, Failure>> fetchEntries({int? before}) =>
      _guard(
        () async => parseCreditEntryPage(
          await _dataSource.fetchEntries(before: before),
        ),
      );

  @override
  Future<Result<List<CreditTopUp>, Failure>> fetchTopUps() =>
      _guard(() async => parseCreditTopUps(await _dataSource.fetchTopUps()));

  @override
  Future<Result<CreditPaymentDetails, Failure>> fetchPaymentDetails() => _guard(
    () async => parsePaymentDetails(await _dataSource.fetchPaymentDetails()),
    notFound: const BusinessRuleFailure(
      'Top ups are not available yet. Try again later.',
    ),
  );

  @override
  Future<Result<Uint8List, Failure>> fetchPaymentQRCode() => _guard(() async {
    final bytes = await _dataSource.fetchPaymentQRCode();
    if (bytes.isEmpty) {
      throw const DataParsingException(message: 'Payment QR code is empty.');
    }
    return bytes;
  });

  @override
  Future<Result<CreditTopUp, Failure>> requestTopUp({
    required int amount,
    required String payerReference,
    required Uint8List proof,
    required String proofContentType,
    required String idempotencyKey,
  }) async {
    try {
      final json = await _dataSource.requestTopUp(
        amount: amount,
        payerReference: payerReference.trim(),
        proof: proof,
        proofContentType: proofContentType,
        idempotencyKey: idempotencyKey,
      );
      return Ok(parseCreditTopUp(json));
    } on DioException catch (error) {
      final failure = switch (error.response?.statusCode) {
        404 => const BusinessRuleFailure(
          'Top ups are not available yet. Try again later.',
        ),
        409 when _isStillSending(error.response?.data) =>
          const BusinessRuleFailure(
            'Your top up is still being sent. Try again in a moment.',
          ),
        409 => const BusinessRuleFailure(
          'Wait for your pending top ups to be reviewed.',
        ),
        413 => const ValidationFailure(
          'This screenshot is too large. Choose a smaller one.',
        ),
        415 => const ValidationFailure('Choose a JPEG or PNG screenshot.'),
        400 || 422 => ValidationFailure(
          _knownTopUpProblem(error.response?.data) ?? 'Check the amount, reference number and screenshot, then try again.',
        ),
        _ => null,
      };
      return Err(failure ?? _mapFailure(error));
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }

  Future<Result<T, Failure>> _guard<T>(
    Future<T> Function() load, {
    Failure? notFound,
  }) async {
    try {
      return Ok(await load());
    } on DioException catch (error) {
      if (notFound != null && error.response?.statusCode == 404) {
        return Err(notFound);
      }
      return Err(_mapFailure(error));
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }

  Failure _mapFailure(Object error) {
    if (error is DataParsingException) {
      return const ValidationFailure(_loadMessage);
    }
    return FailureMapper.fromException(
      error,
      serverMessage: _unavailableMessage,
      validationMessage: _loadMessage,
    );
  }

  bool _isStillSending(Object? data) =>
      data is Map && data['code'] == 'request_in_progress';

  String? _knownTopUpProblem(Object? data) {
    if (data is! Map) return null;
    return [data['message'], data['detail'], data['error']]
        .whereType<String>()
        .map((text) => text.trim())
        .where(_topUpProblems.contains)
        .firstOrNull;
  }
}

CreditSummary parseCreditSummary(Map<String, dynamic> json) => CreditSummary(
  balance: _readInt(json, 'balance'),
  bookingFee: _readInt(json, 'booking_fee'),
  canTakeBookings: json['can_take_bookings'] == true,
);

CreditEntryPage parseCreditEntryPage(Map<String, dynamic> json) {
  final next = json['next_before'];
  return CreditEntryPage(
    entries: _readItems(json).map(_parseEntry).toList(growable: false),
    nextBefore: next == null ? null : _readInt(json, 'next_before'),
  );
}

List<CreditTopUp> parseCreditTopUps(Map<String, dynamic> json) =>
    _readItems(json).map(parseCreditTopUp).toList(growable: false);

CreditTopUp parseCreditTopUp(Map<String, dynamic> json) {
  final status = CreditTopUpStatus.fromWire(json['status']);
  final reference = SafeParse.toStringValue(json['reference']).trim();
  if (status == null || reference.isEmpty) {
    throw const DataParsingException(message: 'Top up is invalid.');
  }
  return CreditTopUp(
    id: _readInt(json, 'id'),
    reference: reference,
    amount: _readInt(json, 'amount'),
    priceCentavos: _readInt(json, 'price_amount'),
    status: status,
    createdAt: _readTime(json, 'created_at'),
    rejectionReason: SafeParse.toStringValue(json['rejection_reason']).trim(),
  );
}

CreditPaymentDetails parsePaymentDetails(Map<String, dynamic> json) {
  final details = CreditPaymentDetails(
    bankName: SafeParse.toStringValue(json['bank_name']).trim(),
    accountName: SafeParse.toStringValue(json['account_name']).trim(),
    accountNumber: SafeParse.toStringValue(json['account_number']).trim(),
    creditPriceCentavos: _readInt(json, 'credit_base_price_amount'),
    commissionBps: _readInt(json, 'commission_bps'),
  );
  if (details.bankName.isEmpty ||
      details.accountName.isEmpty ||
      details.accountNumber.isEmpty ||
      details.creditPriceCentavos <= 0 ||
      details.commissionBps < 0) {
    throw const DataParsingException(message: 'Payment details are invalid.');
  }
  return details;
}

Iterable<Map<String, dynamic>> _readItems(Map<String, dynamic> json) {
  final rawItems = json['items'];
  if (rawItems is! List) {
    throw const DataParsingException(message: 'Credit list is invalid.');
  }
  return [
    for (final item in rawItems)
      if (item is Map) Map<String, dynamic>.from(item),
  ];
}

CreditEntry _parseEntry(Map<String, dynamic> json) => CreditEntry(
  id: _readInt(json, 'id'),
  kind: CreditEntryKind.fromWire(json['kind']),
  amount: _readInt(json, 'amount'),
  balanceAfter: _readInt(json, 'balance_after'),
  createdAt: _readTime(json, 'created_at'),
  bookingReference: SafeParse.toStringValue(json['booking_reference']).trim(),
  topUpReference: SafeParse.toStringValue(json['top_up_reference']).trim(),
);

DateTime _readTime(Map<String, dynamic> json, String key) {
  final value = DateTime.tryParse(SafeParse.toStringValue(json[key]));
  if (value == null) {
    throw DataParsingException(message: 'Credit time $key is invalid.');
  }
  return value;
}

int _readInt(Map<String, dynamic> json, String key) {
  final value = SafeParse.toNullableDouble(json[key]);
  if (value == null || !value.isFinite || value != value.roundToDouble()) {
    throw DataParsingException(message: 'Credit value $key is invalid.');
  }
  return value.toInt();
}
