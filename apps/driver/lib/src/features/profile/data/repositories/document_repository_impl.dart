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
    } catch (error) {
      return Err(
        FailureMapper.fromException(
          error,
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
      return Ok(
        DriverDocumentSummary.fromDocuments(await _dataSource.fetchStatus()),
      );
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
}
