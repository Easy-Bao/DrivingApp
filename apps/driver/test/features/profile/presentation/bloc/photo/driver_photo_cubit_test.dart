import 'dart:async';
import 'dart:typed_data';

import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/driver_photo_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class _Documents extends Mock implements DocumentRepository {}

DriverDocumentSummary _summary(int id, DriverDocumentStatus status) =>
    DriverDocumentSummary.fromDocuments([
      DriverDocument(
        id: id,
        type: DriverDocumentType.facePhoto,
        status: status,
        contentType: 'image/jpeg',
      ),
    ]);

void main() {
  final first = Uint8List.fromList([1]);
  final second = Uint8List.fromList([2]);
  late _Documents documents;
  late DriverPhotoCubit cubit;

  setUp(() {
    documents = _Documents();
    cubit = DriverPhotoCubit(documents);
    addTearDown(cubit.close);
    when(() => documents.fetchContent(1)).thenAnswer((_) async => Ok(first));
    when(() => documents.fetchContent(2)).thenAnswer((_) async => Ok(second));
  });

  test('loads the photo once and replaces it with a newer one', () async {
    await cubit.sync(_summary(1, DriverDocumentStatus.pending));
    await cubit.sync(_summary(1, DriverDocumentStatus.approved));
    expect(cubit.state, first);
    verify(() => documents.fetchContent(1)).called(1);

    await cubit.sync(_summary(2, DriverDocumentStatus.pending));
    expect(cubit.state, second);
  });

  test('shows no photo when it was rejected or never sent', () async {
    await cubit.sync(_summary(1, DriverDocumentStatus.approved));
    await cubit.sync(_summary(1, DriverDocumentStatus.rejected));
    expect(cubit.state, isNull);

    await cubit.sync(const DriverDocumentSummary({}));
    expect(cubit.state, isNull);
  });

  test('tries again after a failed load', () async {
    when(() => documents.fetchContent(1))
        .thenAnswer((_) async => const Err(NetworkFailure('Offline')));
    await cubit.sync(_summary(1, DriverDocumentStatus.approved));
    expect(cubit.state, isNull);

    when(() => documents.fetchContent(1)).thenAnswer((_) async => Ok(first));
    await cubit.sync(_summary(1, DriverDocumentStatus.approved));
    expect(cubit.state, first);
  });

  test('signing out while the photo loads leaves nothing behind', () async {
    final reply = Completer<Result<Uint8List, Failure>>();
    when(() => documents.fetchContent(1)).thenAnswer((_) => reply.future);
    final loading = cubit.sync(_summary(1, DriverDocumentStatus.approved));
    cubit.reset();
    reply.complete(Ok(first));
    await loading;

    expect(cubit.state, isNull);
  });
}
