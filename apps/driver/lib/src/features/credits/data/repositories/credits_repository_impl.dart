import 'package:driver/src/features/credits/data/datasources/credits_remote_data_source.dart';
import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/domain/repositories/credits_repository.dart';
import 'package:foundation/foundation.dart';

final class CreditsRepositoryImpl({required this._dataSource})
    implements CreditsRepository {
  final CreditsRemoteDataSource _dataSource;

  @override
  Future<Result<CreditSummary, Failure>> fetchSummary() async {
    try {
      return Ok(parseCreditSummary(await _dataSource.fetchSummary()));
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }

  @override
  Future<Result<CreditEntryPage, Failure>> fetchEntries({int? before}) async {
    try {
      return Ok(
        parseCreditEntryPage(await _dataSource.fetchEntries(before: before)),
      );
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }

  Failure _mapFailure(Object error) {
    if (error is DataParsingException) {
      return const ValidationFailure('Unable to load your credits. Try again.');
    }
    return FailureMapper.fromException(
      error,
      serverMessage: 'Credits are unavailable right now. Try again.',
      validationMessage: 'Unable to load your credits. Try again.',
    );
  }
}

CreditSummary parseCreditSummary(Map<String, dynamic> json) => CreditSummary(
  balance: _readInt(json, 'balance'),
  bookingFee: _readInt(json, 'booking_fee'),
  canTakeBookings: json['can_take_bookings'] == true,
);

CreditEntryPage parseCreditEntryPage(Map<String, dynamic> json) {
  final rawItems = json['items'];
  if (rawItems is! List) {
    throw const DataParsingException(message: 'Credit history is invalid.');
  }
  final next = json['next_before'];
  return CreditEntryPage(
    entries: [
      for (final item in rawItems)
        if (item is Map) _parseEntry(Map<String, dynamic>.from(item)),
    ],
    nextBefore: next == null ? null : _readInt(json, 'next_before'),
  );
}

CreditEntry _parseEntry(Map<String, dynamic> json) {
  final createdAt = DateTime.tryParse(
    SafeParse.toStringValue(json['created_at']),
  );
  if (createdAt == null) {
    throw const DataParsingException(message: 'Credit entry time is invalid.');
  }
  return CreditEntry(
    id: _readInt(json, 'id'),
    kind: CreditEntryKind.fromWire(json['kind']),
    amount: _readInt(json, 'amount'),
    balanceAfter: _readInt(json, 'balance_after'),
    createdAt: createdAt,
    bookingReference: SafeParse.toStringValue(json['booking_reference']).trim(),
  );
}

int _readInt(Map<String, dynamic> json, String key) {
  final value = SafeParse.toNullableDouble(json[key]);
  if (value == null || !value.isFinite || value != value.roundToDouble()) {
    throw DataParsingException(message: 'Credit value $key is invalid.');
  }
  return value.toInt();
}
