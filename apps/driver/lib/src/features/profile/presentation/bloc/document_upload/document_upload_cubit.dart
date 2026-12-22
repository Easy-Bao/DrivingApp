import 'dart:typed_data';

import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'document_upload_cubit.freezed.dart';

enum DocumentUploadStatus { idle, uploading, succeeded, failed }

@freezed
abstract class DocumentUploadState with _$DocumentUploadState {
  const factory DocumentUploadState({
    @Default(DocumentUploadStatus.idle) DocumentUploadStatus status,
    DriverDocument? document,
    String? message,
    @Default(DriverDocumentSummary(<DriverDocumentType, DriverDocument>{}))
    DriverDocumentSummary summary,
    @Default(false) bool isLoadingSummary,
    @Default(false) bool hasLoadedSummary,
    String? summaryMessage,
    @Default(<int, Uint8List>{}) Map<int, Uint8List> sentPhotos,
    int? unavailablePhotoId,
  }) = _DocumentUploadState;

  const DocumentUploadState._();

  bool get isUploading => status == DocumentUploadStatus.uploading;
}

class DocumentUploadCubit extends Cubit<DocumentUploadState> {
  DocumentUploadCubit(this.repository, {this.onSummaryUpdated})
    : super(const DocumentUploadState());

  final DocumentRepository repository;
  final void Function(DriverDocumentSummary summary)? onSummaryUpdated;

  Future<void> loadSummary() async {
    if (isClosed || state.isLoadingSummary) return;
    emit(state.copyWith(isLoadingSummary: true, summaryMessage: null));
    final result = await repository.fetchSummary();
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoadingSummary: false,
          summaryMessage: ErrorHandler.getErrorMessage(failure),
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

  Future<void> loadSentPhoto(DriverDocument document) async {
    final id = document.id;
    if (isClosed || !document.isPhoto || state.sentPhotos.containsKey(id)) {
      return;
    }
    emit(state.copyWith(unavailablePhotoId: null));
    final result = await repository.fetchContent(id);
    if (isClosed) return;
    result.fold(
      (_) => emit(state.copyWith(unavailablePhotoId: id)),
      (bytes) =>
          emit(state.copyWith(sentPhotos: {...state.sentPhotos, id: bytes})),
    );
  }

  Future<void> submit({
    required DriverDocumentType type,
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (isClosed || state.isUploading) return;
    emit(
      state.copyWith(
        status: DocumentUploadStatus.uploading,
        document: null,
        message: null,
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
            message: ErrorHandler.getErrorMessage(failure),
          ),
        ),
        (document) {
          final nextSummary = state.summary.withUpload(document);
          emit(
            state.copyWith(
              status: DocumentUploadStatus.succeeded,
              document: document,
              summary: nextSummary,
              sentPhotos: {...state.sentPhotos, document.id: bytes},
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
          message: ErrorHandler.getErrorMessage(error),
        ),
      );
    }
  }

  void reset() {
    if (isClosed) return;
    emit(
      state.copyWith(
        status: DocumentUploadStatus.idle,
        document: null,
        message: null,
      ),
    );
  }
}
