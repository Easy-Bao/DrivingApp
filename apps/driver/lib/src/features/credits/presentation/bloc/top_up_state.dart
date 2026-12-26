import 'dart:typed_data';

import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'top_up_state.freezed.dart';

enum TopUpStep {
  amount(1, 'Amount', 'Choose amount'),
  payment(2, 'Payment', 'Pay with your bank app'),
  proof(3, 'Proof', 'Upload proof of payment');

  const TopUpStep(this.number, this.shortLabel, this.title);

  final int number;
  final String shortLabel;
  final String title;
}

@freezed
abstract class TopUpState with _$TopUpState {
  const factory TopUpState({
    @Default(TopUpStep.amount) TopUpStep step,
    CreditPaymentDetails? details,
    Uint8List? qrCode,
    @Default(false) bool isLoadingQrCode,
    String? qrCodeErrorMessage,
    @Default(false) bool isLoading,
    String? loadErrorMessage,
    @Default(100) int amount,
    @Default(false) bool isCustomAmount,
    String? amountErrorMessage,
    Uint8List? proof,
    String? proofContentType,
    @Default(false) bool isSubmitting,
    String? submitErrorMessage,
    CreditTopUp? created,
  }) = _TopUpState;

  const TopUpState._();

  double get totalPesos => (details?.totalPriceFor(amount) ?? 0) / 100;

  bool get hasValidAmount =>
      amountErrorMessage == null &&
      amount >= CreditTopUp.minAmount &&
      amount <= CreditTopUp.maxAmount;

  bool get canAdvanceFromAmount =>
      details != null && hasValidAmount && !isSubmitting && created == null;

  bool get canAdvanceFromPayment =>
      details != null && hasValidAmount && !isSubmitting && created == null;

  bool get canSubmit =>
      details != null &&
      hasValidAmount &&
      proof != null &&
      !isSubmitting &&
      created == null;
}
