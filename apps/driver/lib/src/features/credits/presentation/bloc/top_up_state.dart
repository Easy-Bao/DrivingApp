import 'dart:typed_data';

import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:equatable/equatable.dart';

enum TopUpStep {
  amount(1, 'Amount', 'Choose amount'),
  payment(2, 'Payment', 'Pay with your bank app'),
  proof(3, 'Proof', 'Upload proof of payment');

  const TopUpStep(this.number, this.shortLabel, this.title);

  final int number;
  final String shortLabel;
  final String title;
}

class const TopUpState({
  this.step = TopUpStep.amount,
  this.details,
  this.qrCode,
  this.isLoadingQrCode = false,
  this.qrCodeErrorMessage,
  this.isLoading = false,
  this.loadErrorMessage,
  this.amount = 100,
  this.isCustomAmount = false,
  this.amountErrorMessage,
  this.proof,
  this.proofContentType,
  this.isSubmitting = false,
  this.submitErrorMessage,
  this.created,
}) extends Equatable {
  static const _unset = Object();

  final TopUpStep step;
  final CreditPaymentDetails? details;
  final Uint8List? qrCode;
  final bool isLoadingQrCode;
  final String? qrCodeErrorMessage;
  final bool isLoading;
  final String? loadErrorMessage;
  final int amount;
  final bool isCustomAmount;
  final String? amountErrorMessage;
  final Uint8List? proof;
  final String? proofContentType;
  final bool isSubmitting;
  final String? submitErrorMessage;
  final CreditTopUp? created;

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

  TopUpState copyWith({
    TopUpStep? step,
    CreditPaymentDetails? details,
    Object? qrCode = _unset,
    bool? isLoadingQrCode,
    Object? qrCodeErrorMessage = _unset,
    bool? isLoading,
    Object? loadErrorMessage = _unset,
    int? amount,
    bool? isCustomAmount,
    Object? amountErrorMessage = _unset,
    Object? proof = _unset,
    Object? proofContentType = _unset,
    bool? isSubmitting,
    Object? submitErrorMessage = _unset,
    CreditTopUp? created,
  }) => TopUpState(
    step: step ?? this.step,
    details: details ?? this.details,
    qrCode: identical(qrCode, _unset) ? this.qrCode : qrCode as Uint8List?,
    isLoadingQrCode: isLoadingQrCode ?? this.isLoadingQrCode,
    qrCodeErrorMessage: identical(qrCodeErrorMessage, _unset)
        ? this.qrCodeErrorMessage
        : qrCodeErrorMessage as String?,
    isLoading: isLoading ?? this.isLoading,
    loadErrorMessage: identical(loadErrorMessage, _unset)
        ? this.loadErrorMessage
        : loadErrorMessage as String?,
    amount: amount ?? this.amount,
    isCustomAmount: isCustomAmount ?? this.isCustomAmount,
    amountErrorMessage: identical(amountErrorMessage, _unset)
        ? this.amountErrorMessage
        : amountErrorMessage as String?,
    proof: identical(proof, _unset) ? this.proof : proof as Uint8List?,
    proofContentType: identical(proofContentType, _unset)
        ? this.proofContentType
        : proofContentType as String?,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    submitErrorMessage: identical(submitErrorMessage, _unset)
        ? this.submitErrorMessage
        : submitErrorMessage as String?,
    created: created ?? this.created,
  );

  @override
  List<Object?> get props => [
    step,
    details,
    qrCode,
    isLoadingQrCode,
    qrCodeErrorMessage,
    isLoading,
    loadErrorMessage,
    amount,
    isCustomAmount,
    amountErrorMessage,
    proof,
    proofContentType,
    isSubmitting,
    submitErrorMessage,
    created,
  ];
}
