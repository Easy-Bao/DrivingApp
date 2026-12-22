import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum DriverVerification {
  unknown,
  needsDocuments,
  needsFacePhoto,
  underReview,
  verified,
}

class DriverVerificationCubit extends Cubit<DriverVerification> {
  DriverVerificationCubit(this._repository) : super(DriverVerification.unknown);

  final DocumentRepository _repository;
  bool _isLoading = false;

  Future<void> load() async {
    if (isClosed || _isLoading) return;
    _isLoading = true;
    try {
      final result = await _repository.fetchSummary();
      if (isClosed) return;
      result.fold((_) {}, (summary) => emit(_verificationOf(summary)));
    } finally {
      _isLoading = false;
    }
  }

  void documentsSubmitted() {
    if (!isClosed && state != DriverVerification.verified) {
      emit(DriverVerification.underReview);
    }
  }

  void syncSummary(DriverDocumentSummary summary) {
    if (!isClosed) emit(_verificationOf(summary));
  }

  void reset() {
    if (!isClosed) emit(DriverVerification.unknown);
  }

  static DriverVerification _verificationOf(DriverDocumentSummary summary) {
    if (summary.verified) {
      return summary.needsFacePhoto
          ? DriverVerification.needsFacePhoto
          : DriverVerification.verified;
    }
    if (summary.needsUpload) return DriverVerification.needsDocuments;
    return DriverVerification.underReview;
  }
}
