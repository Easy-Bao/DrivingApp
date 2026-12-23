import 'dart:typed_data';

import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/domain/repositories/credits_repository.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';

class TopUpCubit({required this._repository}) extends Cubit<TopUpState> {
  static const maxProofBytes = 5 * 1024 * 1024;

  final CreditsRepository _repository;
  (int, String, Uint8List)? _sentDraft;
  String _idempotencyKey = '';

  this : super(const TopUpState());

  Future<void> load() async {
    if (isClosed || state.isLoading) return;
    emit(
      state.copyWith(
        isLoading: true,
        loadErrorMessage: null,
        qrCodeErrorMessage: null,
      ),
    );
    final (detailsResult, qrResult) = await (
      _repository.fetchPaymentDetails(),
      _repository.fetchPaymentQRCode(),
    ).wait;
    if (isClosed) return;
    switch ((detailsResult, qrResult)) {
      case (Ok(value: final details), Ok(value: final qrCode)):
        emit(
          state.copyWith(
            details: details,
            qrCode: qrCode,
            qrCodeErrorMessage: null,
            isLoading: false,
            loadErrorMessage: null,
          ),
        );
      case (Ok(value: final details), Err(:final failure)):
        emit(
          state.copyWith(
            details: details,
            qrCode: null,
            qrCodeErrorMessage: ErrorHandler.getErrorMessage(failure),
            isLoading: false,
            loadErrorMessage: null,
          ),
        );
      case (Err(:final failure), _):
        emit(
          state.copyWith(
            isLoading: false,
            loadErrorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        );
    }
  }

  Future<void> retryQrCode() async {
    if (isClosed || state.isLoadingQrCode || state.details == null) return;
    emit(state.copyWith(isLoadingQrCode: true, qrCodeErrorMessage: null));
    final result = await _repository.fetchPaymentQRCode();
    if (isClosed) return;
    switch (result) {
      case Ok(value: final qrCode):
        emit(
          state.copyWith(
            qrCode: qrCode,
            isLoadingQrCode: false,
            qrCodeErrorMessage: null,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            isLoadingQrCode: false,
            qrCodeErrorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        );
    }
  }

  void selectAmount(int amount) {
    if (isClosed || state.isSubmitting || state.created != null) return;
    if (amount < CreditTopUp.minAmount || amount > CreditTopUp.maxAmount) {
      return;
    }
    emit(
      state.copyWith(
        amount: amount,
        isCustomAmount: false,
        amountErrorMessage: null,
        submitErrorMessage: null,
      ),
    );
  }

  void enableCustomAmount() {
    if (isClosed || state.isSubmitting || state.created != null) return;
    if (state.isCustomAmount) return;
    emit(
      state.copyWith(
        isCustomAmount: true,
        amountErrorMessage: null,
        submitErrorMessage: null,
      ),
    );
  }

  void setCustomAmount(String raw) {
    if (isClosed || state.isSubmitting || state.created != null) return;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      emit(
        state.copyWith(
          isCustomAmount: true,
          amountErrorMessage: 'Enter an amount from 50 to 5,000 credits.',
          submitErrorMessage: null,
        ),
      );
      return;
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null ||
        parsed < CreditTopUp.minAmount ||
        parsed > CreditTopUp.maxAmount) {
      emit(
        state.copyWith(
          isCustomAmount: true,
          amountErrorMessage: 'Choose an amount from 50 to 5,000 credits.',
          submitErrorMessage: null,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        amount: parsed,
        isCustomAmount: true,
        amountErrorMessage: null,
        submitErrorMessage: null,
      ),
    );
  }

  void reportProofError(String message) {
    if (isClosed || state.isSubmitting) return;
    emit(state.copyWith(submitErrorMessage: message));
  }

  String? attachProof(Uint8List bytes) {
    if (isClosed || state.isSubmitting) return null;
    final contentType = imageContentType(bytes);
    final String? error = switch (bytes) {
      _ when bytes.isEmpty => 'Choose a screenshot of your payment.',
      _ when bytes.lengthInBytes > maxProofBytes =>
        'This screenshot is larger than 5 MB. Choose a smaller one.',
      _ when contentType == null => 'Choose a JPEG or PNG screenshot.',
      _ => null,
    };
    emit(
      state.copyWith(
        proof: error == null ? bytes : null,
        proofContentType: error == null ? contentType : null,
        submitErrorMessage: error,
      ),
    );
    return error;
  }

  void removeProof() {
    if (isClosed || state.isSubmitting) return;
    emit(
      state.copyWith(
        proof: null,
        proofContentType: null,
        submitErrorMessage: null,
      ),
    );
  }

  void nextStep() {
    if (isClosed || state.isSubmitting || state.created != null) return;
    switch (state.step) {
      case TopUpStep.amount:
        if (!state.canAdvanceFromAmount) return;
        emit(state.copyWith(step: TopUpStep.payment, submitErrorMessage: null));
      case TopUpStep.payment:
        if (!state.canAdvanceFromPayment) return;
        emit(state.copyWith(step: TopUpStep.proof, submitErrorMessage: null));
      case TopUpStep.proof:
        return;
    }
  }

  bool previousStep() {
    if (isClosed || state.isSubmitting || state.created != null) return false;
    switch (state.step) {
      case TopUpStep.amount:
        return false;
      case TopUpStep.payment:
        emit(state.copyWith(step: TopUpStep.amount, submitErrorMessage: null));
        return true;
      case TopUpStep.proof:
        emit(state.copyWith(step: TopUpStep.payment, submitErrorMessage: null));
        return true;
    }
  }

  void goToStep(TopUpStep target) {
    if (isClosed ||
        state.isSubmitting ||
        state.created != null ||
        target.number >= state.step.number) {
      return;
    }
    emit(state.copyWith(step: target, submitErrorMessage: null));
  }

  Future<void> submit({String payerReference = ''}) async {
    final proof = state.proof;
    final contentType = state.proofContentType;
    if (isClosed || !state.canSubmit || proof == null || contentType == null) {
      return;
    }
    emit(state.copyWith(isSubmitting: true, submitErrorMessage: null));
    final draft = (state.amount, payerReference.trim(), proof);
    if (draft != _sentDraft) {
      _sentDraft = draft;
      _idempotencyKey = newIdempotencyKey();
    }
    final result = await _repository.requestTopUp(
      amount: state.amount,
      payerReference: payerReference,
      proof: proof,
      proofContentType: contentType,
      idempotencyKey: _idempotencyKey,
    );
    if (isClosed) return;
    switch (result) {
      case Ok(value: final topUp):
        emit(state.copyWith(isSubmitting: false, created: topUp));
      case Err(:final failure):
        emit(
          state.copyWith(
            isSubmitting: false,
            submitErrorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        );
    }
  }
}

String? imageContentType(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff) {
    return 'image/jpeg';
  }
  const pngSignature = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  if (bytes.length >= pngSignature.length) {
    for (final (index, byte) in pngSignature.indexed) {
      if (bytes[index] != byte) return null;
    }
    return 'image/png';
  }
  return null;
}
