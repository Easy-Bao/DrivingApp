import 'package:equatable/equatable.dart';

enum CreditTopUpStatus {
  pending('pending', 'Under review'),
  approved('approved', 'Approved'),
  rejected('rejected', 'Not approved');

  const CreditTopUpStatus(this.wireValue, this.label);

  final String wireValue;
  final String label;

  static CreditTopUpStatus? fromWire(Object? value) {
    for (final status in values) {
      if (status.wireValue == value) return status;
    }
    return null;
  }
}

class const CreditTopUp({
  required this.id,
  required this.reference,
  required this.amount,
  required this.status,
  required this.createdAt,
  this.rejectionReason = '',
}) extends Equatable {
  static const minAmount = 50;
  static const maxAmount = 5000;
  static const maxPendingCount = 3;
  static const suggestedAmounts = <int>[50, 100, 200, 500];

  final int id;
  final String reference;
  final int amount;
  final CreditTopUpStatus status;
  final DateTime createdAt;
  final String rejectionReason;

  @override
  List<Object> get props => [
    id,
    reference,
    amount,
    status,
    createdAt,
    rejectionReason,
  ];
}

class const CreditPaymentDetails({
  required this.bankName,
  required this.accountName,
  required this.accountNumber,
}) extends Equatable {
  final String bankName;
  final String accountName;
  final String accountNumber;

  @override
  List<Object> get props => [bankName, accountName, accountNumber];
}
