import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:driver/src/features/profile/data/datasources/document_remote_data_source.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:foundation/foundation.dart';

final class DocumentRepositoryImpl implements DocumentRepository {
  const DocumentRepositoryImpl(this._dataSource);

  final DocumentRemoteDataSource _dataSource;

  @override
  Future<Result<DriverDocument, Failure>> upload({
    required DriverDocumentType type,
    required List<int> bytes,
    required String contentType,
  }) async {
    try {
      return Ok(
        await _dataSource.upload(
          type: type,
          bytes: bytes,
          contentType: contentType,
        ),
      );
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;
      if (statusCode == 413) {
        return const Err(
          ValidationFailure(
            'This photo is larger than 10 MB. Choose a smaller one.',
          ),
        );
      }
      if (statusCode == 415) {
        return Err(
          ValidationFailure(
            type == DriverDocumentType.facePhoto
                ? 'Choose a JPEG or PNG photo.'
                : 'Choose a PDF, JPEG, or PNG file.',
          ),
        );
      }
      if (statusCode == 409) {
        return const Err(
          ValidationFailure(
            'This photo was already sent for another document. Take a new one.',
          ),
        );
      }
      if (statusCode == 422) {
        return const Err(
          ValidationFailure(
            'The photo is cut off or too small to read. Take it again.',
          ),
        );
      }
      return Err(
        FailureMapper.fromException(
          error,
          validationMessage: 'This document could not be accepted. Check the photo and try again.',
          serverMessage: 'Unable to upload the document. Try again.',
          networkMessage:
              'Unable to upload the document. Check your connection.',
          timeoutMessage: 'Unable to upload the document. Try again.',
        ),
      );
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          validationMessage: 'This document could not be accepted. Check the photo and try again.',
          serverMessage: 'Unable to upload the document. Try again.',
          networkMessage:
              'Unable to upload the document. Check your connection.',
          timeoutMessage: 'Unable to upload the document. Try again.',
        ),
      );
    }
  }

  @override
  Future<Result<DriverDocumentSummary, Failure>> fetchSummary() async {
    try {
      return Ok(await _dataSource.fetchStatus());
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to load your documents. Try again.',
          networkMessage: 'Unable to connect. Try again.',
          timeoutMessage: 'Unable to load your documents. Try again.',
        ),
      );
    }
  }

  @override
  Future<Result<Uint8List, Failure>> fetchContent(int documentId) async {
    try {
      return Ok(await _dataSource.fetchContent(documentId));
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
          serverMessage: 'Unable to load your photo. Try again.',
          networkMessage: 'Unable to connect. Try again.',
          timeoutMessage: 'Unable to load your photo. Try again.',
        ),
      );
    }
  }
}
