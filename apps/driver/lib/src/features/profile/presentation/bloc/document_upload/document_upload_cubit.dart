import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';

enum DocumentUploadStatus { idle, uploading, succeeded, failed }

class const DocumentUploadState({
  this.status = DocumentUploadStatus.idle,
  this.document,
  this.message,
  this.summary = const DriverDocumentSummary(
    <DriverDocumentType, DriverDocument>{},
  ),
  this.isLoadingSummary = false,
  this.hasLoadedSummary = false,
  this.summaryMessage,
}) extends Equatable {
  final DocumentUploadStatus status;
  final DriverDocument? document;
  final String? message;
  final DriverDocumentSummary summary;
  final bool isLoadingSummary;
  final bool hasLoadedSummary;
  final String? summaryMessage;

  bool get isUploading => status == DocumentUploadStatus.uploading;

  DocumentUploadState copyWith({
    DocumentUploadStatus? status,
    DriverDocument? Function()? document,
    String? Function()? message,
    DriverDocumentSummary? summary,
    bool? isLoadingSummary,
    bool? hasLoadedSummary,
    String? Function()? summaryMessage,
  }) => DocumentUploadState(
    status: status ?? this.status,
    document: document != null ? document() : this.document,
    message: message != null ? message() : this.message,
    summary: summary ?? this.summary,
    isLoadingSummary: isLoadingSummary ?? this.isLoadingSummary,
    hasLoadedSummary: hasLoadedSummary ?? this.hasLoadedSummary,
    summaryMessage: summaryMessage != null
        ? summaryMessage()
        : this.summaryMessage,
  );

  @override
  List<Object?> get props => [
    status,
    document,
    message,
    summary,
    isLoadingSummary,
    hasLoadedSummary,
    summaryMessage,
  ];
}

class DocumentUploadCubit extends Cubit<DocumentUploadState> {
  DocumentUploadCubit(this.repository, {this.onSummaryUpdated})
    : super(const DocumentUploadState());

  final DocumentRepository repository;
  final void Function(DriverDocumentSummary summary)? onSummaryUpdated;

  Future<void> loadSummary() async {
    if (isClosed || state.isLoadingSummary) return;
    emit(state.copyWith(isLoadingSummary: true, summaryMessage: () => null));
    final result = await repository.fetchSummary();
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoadingSummary: false,
          summaryMessage: () => ErrorHandler.getErrorMessage(failure),
        ),
      ),
      (summary) {
        emit(
          state.copyWith(
            isLoadingSummary: false,
            hasLoadedSummary: true,
            summary: summary,
          ),
        );
        onSummaryUpdated?.call(summary);
      },
    );
  }

  Future<void> submit({
    required DriverDocumentType type,
    required List<int> bytes,
    required String contentType,
  }) async {
    if (isClosed || state.isUploading) return;
    emit(
      state.copyWith(
        status: DocumentUploadStatus.uploading,
        document: () => null,
        message: () => null,
      ),
    );

    try {
      final result = await repository.upload(
        type: type,
        bytes: bytes,
        contentType: contentType,
      );
      if (isClosed) return;
      result.fold(
        (failure) => emit(
          state.copyWith(
            status: DocumentUploadStatus.failed,
            message: () => ErrorHandler.getErrorMessage(failure),
          ),
        ),
        (document) {
          final nextSummary = state.summary.withUpload(document);
          emit(
            state.copyWith(
              status: DocumentUploadStatus.succeeded,
              document: () => document,
              summary: nextSummary,
            ),
          );
          onSummaryUpdated?.call(nextSummary);
        },
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: DocumentUploadStatus.failed,
          message: () => ErrorHandler.getErrorMessage(error),
        ),
      );
    }
  }

  void reset() {
    if (isClosed) return;
    emit(
      state.copyWith(
        status: DocumentUploadStatus.idle,
        document: () => null,
        message: () => null,
      ),
    );
  }
}
