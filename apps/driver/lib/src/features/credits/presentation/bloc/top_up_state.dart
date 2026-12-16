import 'dart:typed_data';

import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:equatable/equatable.dart';

class const TopUpState({
  this.details,
  this.qrCode,
  this.isLoading = false,
  this.loadErrorMessage,
  this.amount = 100,
  this.proof,
  this.proofContentType,
  this.isSubmitting = false,
  this.submitErrorMessage,
  this.created,
}) extends Equatable {
  static const _unset = Object();

  final CreditPaymentDetails? details;
  final Uint8List? qrCode;
  final bool isLoading;
  final String? loadErrorMessage;
  final int amount;
  final Uint8List? proof;
  final String? proofContentType;
  final bool isSubmitting;
  final String? submitErrorMessage;
  final CreditTopUp? created;

  bool get canSubmit =>
      details != null && proof != null && !isSubmitting && created == null;

  TopUpState copyWith({
    CreditPaymentDetails? details,
    Uint8List? qrCode,
    bool? isLoading,
    Object? loadErrorMessage = _unset,
    int? amount,
    Object? proof = _unset,
    Object? proofContentType = _unset,
    bool? isSubmitting,
    Object? submitErrorMessage = _unset,
    CreditTopUp? created,
  }) => TopUpState(
    details: details ?? this.details,
    qrCode: qrCode ?? this.qrCode,
    isLoading: isLoading ?? this.isLoading,
    loadErrorMessage: identical(loadErrorMessage, _unset)
        ? this.loadErrorMessage
        : loadErrorMessage as String?,
    amount: amount ?? this.amount,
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
    details,
    qrCode,
    isLoading,
    loadErrorMessage,
    amount,
    proof,
    proofContentType,
    isSubmitting,
    submitErrorMessage,
    created,
  ];
}
