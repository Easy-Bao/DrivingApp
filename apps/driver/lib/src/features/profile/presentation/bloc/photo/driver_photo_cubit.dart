import 'dart:typed_data';

import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DriverPhotoCubit extends Cubit<Uint8List?> {
  DriverPhotoCubit(this._repository) : super(null);

  final DocumentRepository _repository;
  int? _photoId;

  Future<void> sync(DriverDocumentSummary summary) async {
    if (isClosed) return;
    final photo = summary.latest[DriverDocumentType.facePhoto];
    final id = photo == null || summary.needsFacePhoto ? null : photo.id;
    if (id == _photoId) return;
    _photoId = id;
    if (id == null) return emit(null);

    final result = await _repository.fetchContent(id);
    if (isClosed || id != _photoId) return;
    result.fold((_) => _photoId = null, emit);
  }

  void reset() {
    _photoId = null;
    if (!isClosed) emit(null);
  }
}
