import 'dart:typed_data';

import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:foundation/foundation.dart';

abstract interface class DocumentRepository {
  Future<Result<DriverDocument, Failure>> upload({
    required DriverDocumentType type,
    required List<int> bytes,
    required String contentType,
  });

  Future<Result<DriverDocumentSummary, Failure>> fetchSummary();

  Future<Result<Uint8List, Failure>> fetchContent(int documentId);
}
