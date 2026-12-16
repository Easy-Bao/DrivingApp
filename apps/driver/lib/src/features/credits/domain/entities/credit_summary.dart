import 'package:equatable/equatable.dart';

class const CreditSummary({
  required this.balance,
  required this.bookingFee,
  required this.canTakeBookings,
}) extends Equatable {
  static const lowBookingsThreshold = 4;

  final int balance;
  final int bookingFee;
  final bool canTakeBookings;

  int get bookingsLeft =>
      bookingFee <= 0 || balance <= 0 ? 0 : balance ~/ bookingFee;

  bool get isLow => bookingsLeft < lowBookingsThreshold;

  @override
  List<Object> get props => [balance, bookingFee, canTakeBookings];
}
