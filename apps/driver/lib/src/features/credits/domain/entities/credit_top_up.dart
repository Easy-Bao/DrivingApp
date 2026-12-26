import 'package:freezed_annotation/freezed_annotation.dart';

part 'credit_top_up.freezed.dart';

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

@freezed
abstract class CreditTopUp with _$CreditTopUp {
  const factory CreditTopUp({
    required int id,
    required String reference,
    required int amount,
    required int priceCentavos,
    required CreditTopUpStatus status,
    required DateTime createdAt,
    @Default('') String rejectionReason,
  }) = _CreditTopUp;

  static const minAmount = 50;
  static const maxAmount = 5000;
  static const maxPendingCount = 3;
  static const suggestedAmounts = <int>[50, 100, 200, 500];
}

@freezed
abstract class CreditPaymentDetails with _$CreditPaymentDetails {
  const factory CreditPaymentDetails({
    required String bankName,
    required String accountName,
    required String accountNumber,
    required int creditPriceCentavos,
    required int commissionBps,
  }) = _CreditPaymentDetails;

  const CreditPaymentDetails._();

  int basePriceFor(int credits) => credits * creditPriceCentavos;

  int commissionFor(int credits) =>
      basePriceFor(credits) * commissionBps ~/ 10000;

  int totalPriceFor(int credits) =>
      basePriceFor(credits) + commissionFor(credits);

  String get commissionPercentLabel {
    final percent = commissionBps / 100;
    return percent == percent.roundToDouble()
        ? '${percent.round()}%'
        : '$percent%';
  }
}
