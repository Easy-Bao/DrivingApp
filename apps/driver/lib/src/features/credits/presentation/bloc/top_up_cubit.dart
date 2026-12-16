import 'dart:typed_data';

import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/domain/repositories/credits_repository.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';

class TopUpCubit({required this._repository}) extends Cubit<TopUpState> {
  static const maxProofBytes = 5 * 1024 * 1024;

  final CreditsRepository _repository;

  this : super(const TopUpState());

  Future<void> load() async {
    if (isClosed || state.isLoading) return;
    emit(state.copyWith(isLoading: true, loadErrorMessage: null));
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
            isLoading: false,
            loadErrorMessage: null,
          ),
        );
      case (Err(:final failure), _) || (_, Err(:final failure)):
        emit(
          state.copyWith(
            isLoading: false,
            loadErrorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        );
    }
  }

  void selectAmount(int amount) {
    if (isClosed || state.isSubmitting || state.created != null) return;
    if (amount < CreditTopUp.minAmount || amount > CreditTopUp.maxAmount) {
      return;
    }
    emit(state.copyWith(amount: amount, submitErrorMessage: null));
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

  Future<void> submit({String payerReference = ''}) async {
    final proof = state.proof;
    final contentType = state.proofContentType;
    if (isClosed || !state.canSubmit || proof == null || contentType == null) {
      return;
    }
    emit(state.copyWith(isSubmitting: true, submitErrorMessage: null));
    final result = await _repository.requestTopUp(
      amount: state.amount,
      payerReference: payerReference,
      proof: proof,
      proofContentType: contentType,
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
