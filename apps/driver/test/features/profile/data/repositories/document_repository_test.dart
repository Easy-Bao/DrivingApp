import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:driver/src/features/profile/data/datasources/document_remote_data_source.dart';
import 'package:driver/src/features/profile/data/repositories/document_repository_impl.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

class _RefusingDataSource(final int statusCode)
    implements DocumentRemoteDataSource {
  @override
  Future<Uint8List> fetchContent(int documentId) => throw UnimplementedError();

  @override
  Future<DriverDocumentSummary> fetchStatus() => throw UnimplementedError();

  @override
  Future<DriverDocument> upload({
    required DriverDocumentType type,
    required List<int> bytes,
    required String contentType,
  }) {
    final request = RequestOptions();
    throw DioException(
      requestOptions: request,
      response: Response<void>(requestOptions: request, statusCode: statusCode),
    );
  }
}

void main() {
  test('explains why a photo was refused', () async {
    for (final (statusCode, message) in const [
      (
        409,
        'This photo was already sent for another document. Take a new one.',
      ),
      (413, 'This photo is larger than 10 MB. Choose a smaller one.'),
      (415, 'Choose a JPEG or PNG photo.'),
      (422, 'The photo is cut off or too small to read. Take it again.'),
    ]) {
      final result =
          await DocumentRepositoryImpl(_RefusingDataSource(statusCode)).upload(
            type: DriverDocumentType.facePhoto,
            bytes: const [1],
            contentType: 'image/png',
          );

      expect(
        result.fold((failure) => failure, (_) => null),
        ValidationFailure(message),
        reason: '$statusCode',
      );
    }
  });
}
