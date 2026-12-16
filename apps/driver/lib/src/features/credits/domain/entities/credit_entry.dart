import 'package:equatable/equatable.dart';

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

class const CreditEntry({
  required this.id,
  required this.kind,
  required this.amount,
  required this.balanceAfter,
  required this.createdAt,
  this.bookingReference = '',
  this.topUpReference = '',
}) extends Equatable {
  final int id;
  final CreditEntryKind kind;
  final int amount;
  final int balanceAfter;
  final DateTime createdAt;
  final String bookingReference;
  final String topUpReference;

  @override
  List<Object> get props => [
    id,
    kind,
    amount,
    balanceAfter,
    createdAt,
    bookingReference,
    topUpReference,
  ];
}

class const CreditEntryPage({required this.entries, this.nextBefore})
    extends Equatable {
  final List<CreditEntry> entries;
  final int? nextBefore;

  bool get hasMore => nextBefore != null;

  @override
  List<Object?> get props => [entries, nextBefore];
}
