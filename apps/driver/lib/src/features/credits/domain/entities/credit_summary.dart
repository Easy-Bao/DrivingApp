import 'package:freezed_annotation/freezed_annotation.dart';

part 'credit_summary.freezed.dart';

@freezed
abstract class CreditSummary with _$CreditSummary {
  const factory CreditSummary({
    required int balance,
    required int bookingFee,
    required bool canTakeBookings,
  }) = _CreditSummary;

  const CreditSummary._();

  static const lowBookingsThreshold = 4;

  int get bookingsLeft =>
      bookingFee <= 0 || balance <= 0 ? 0 : balance ~/ bookingFee;

  bool get isLow => bookingsLeft < lowBookingsThreshold;
}
