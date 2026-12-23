import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum DriverVerification {
  unknown,
  needsDocuments,
  needsFacePhoto,
  underReview,
  verified;

  bool get isAccountVerified => this == verified || this == needsFacePhoto;

  bool get allowsDetailChanges => this == needsDocuments || this == underReview;
}

class DriverVerificationCubit extends Cubit<DriverVerification> {
  DriverVerificationCubit(this._repository, {this.onSummary})
    : super(DriverVerification.unknown);

  final DocumentRepository _repository;
  final void Function(DriverDocumentSummary summary)? onSummary;
  bool _isLoading = false;

  Future<void> load() async {
    if (isClosed || _isLoading) return;
    _isLoading = true;
    try {
      final result = await _repository.fetchSummary();
      if (isClosed) return;
      result.fold((_) {}, syncSummary);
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
    if (isClosed) return;
    emit(_verificationOf(summary));
    onSummary?.call(summary);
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
