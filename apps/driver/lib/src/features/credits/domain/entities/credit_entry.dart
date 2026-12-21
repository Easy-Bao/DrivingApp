import 'package:freezed_annotation/freezed_annotation.dart';

part 'credit_entry.freezed.dart';

enum CreditEntryKind {
  welcome('welcome', 'Welcome credits'),
  bookingFee('booking_fee', 'Booking'),
  topUp('top_up', 'Top up'),
  cancellationPenalty('cancellation_penalty', 'Cancellation penalty'),
  bookingFeeRefund('booking_fee_refund', 'Booking fee refund'),
  penaltyRefund('cancellation_penalty_refund', 'Penalty refund'),
  other('', 'Adjustment');

  const CreditEntryKind(this.wireValue, this.label);

  final String wireValue;
  final String label;

  static CreditEntryKind fromWire(Object? value) {
    final normalized = value is String ? value.trim().toLowerCase() : '';
    for (final kind in values) {
      if (kind != other && kind.wireValue == normalized) return kind;
    }
    return other;
  }
}

@freezed
abstract class CreditEntry with _$CreditEntry {
  const factory CreditEntry({
    required int id,
    required CreditEntryKind kind,
    required int amount,
    required int balanceAfter,
    required DateTime createdAt,
    @Default('') String bookingReference,
    @Default('') String topUpReference,
  }) = _CreditEntry;
}

@freezed
abstract class CreditEntryPage with _$CreditEntryPage {
  const factory CreditEntryPage({
    required List<CreditEntry> entries,
    int? nextBefore,
  }) = _CreditEntryPage;

  const CreditEntryPage._();

  bool get hasMore => nextBefore != null;
}
