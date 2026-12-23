import 'dart:typed_data';

import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/verification/driver_verification_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

class _Documents(this.result) implements DocumentRepository {
  @override
  Future<Result<Uint8List, Failure>> fetchContent(int documentId) =>
      throw UnimplementedError();

  Result<DriverDocumentSummary, Failure> result;

  @override
  Future<Result<DriverDocumentSummary, Failure>> fetchSummary() async => result;

  @override
  Future<Result<DriverDocument, Failure>> upload({
    required DriverDocumentType type,
    required List<int> bytes,
    required String contentType,
  }) => throw UnimplementedError();
}

DriverDocument _document(
  DriverDocumentType type,
  DriverDocumentStatus status,
) => DriverDocument(
  id: type.index + 1,
  type: type,
  status: status,
  contentType: 'image/jpeg',
);

DriverDocumentSummary _summary(
  DriverDocumentStatus Function(DriverDocumentType type) statusOf, {
  bool verified = false,
  bool? canGoOnline,
}) => DriverDocumentSummary.fromDocuments(
  <DriverDocument>[
    for (final type in DriverDocumentType.values)
      if (statusOf(type) != DriverDocumentStatus.missing)
        _document(type, statusOf(type)),
  ],
  verified: verified,
  canGoOnline: canGoOnline,
);

void main() {
  test('requires the license, vehicle papers and both photos', () {
    expect(DriverDocumentType.values.map((type) => type.apiValue), <String>[
      'driver_license',
      'vehicle_registration',
      'vehicle_photo',
      'face_photo',
    ]);
  });

  test('a missing or rejected document needs an upload', () {
    final missingFace = _summary(
      (type) => type == DriverDocumentType.facePhoto
          ? DriverDocumentStatus.missing
          : DriverDocumentStatus.pending,
    );
    final rejectedLicense = _summary(
      (type) => type == DriverDocumentType.driverLicense
          ? DriverDocumentStatus.rejected
          : DriverDocumentStatus.approved,
    );

    expect(missingFace.needsUpload, isTrue);
    expect(rejectedLicense.needsUpload, isTrue);
  });

  test('everything submitted and not yet approved is under review', () {
    final summary = _summary((_) => DriverDocumentStatus.pending);

    expect(summary.needsUpload, isFalse);
    expect(summary.isUnderReview, isTrue);
  });

  for (final (type, status, expected) in [
    (
      DriverDocumentType.facePhoto,
      DriverDocumentStatus.missing,
      DriverVerification.needsFacePhoto,
    ),
    (
      DriverDocumentType.facePhoto,
      DriverDocumentStatus.rejected,
      DriverVerification.needsFacePhoto,
    ),
    (
      DriverDocumentType.driverLicense,
      DriverDocumentStatus.rejected,
      DriverVerification.needsRenewal,
    ),
    (
      DriverDocumentType.driverLicense,
      DriverDocumentStatus.pending,
      DriverVerification.renewalInReview,
    ),
  ]) {
    test('a verified driver with a ${status.name} ${type.name}', () {
      final summary = _summary(
        (item) => item == type ? status : DriverDocumentStatus.approved,
        verified: true,
        canGoOnline: false,
      );
      final cubit = DriverVerificationCubit(_Documents(Ok(summary)));
      addTearDown(cubit.close);

      cubit.syncSummary(summary);

      expect(cubit.state, expected);
      expect(cubit.state.isAccountVerified, isTrue);
      expect(cubit.state.allowsDetailChanges, isFalse);
      expect(summary.isComplete, isFalse);
    });
  }

  test('a renewal in review does not stop a driver who can go online', () {
    final summary = _summary(
      (type) => type == DriverDocumentType.driverLicense
          ? DriverDocumentStatus.pending
          : DriverDocumentStatus.approved,
      verified: true,
    );
    final cubit = DriverVerificationCubit(_Documents(Ok(summary)));
    addTearDown(cubit.close);

    cubit.syncSummary(summary);

    expect(cubit.state, DriverVerification.verified);
  });

  test('the cubit follows the document status', () async {
    final documents = _Documents(
      Ok(_summary((_) => DriverDocumentStatus.missing)),
    );
    final cubit = DriverVerificationCubit(documents);
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state, DriverVerification.needsDocuments);

    cubit.documentsSubmitted();
    expect(cubit.state, DriverVerification.underReview);

    documents.result = Ok(
      _summary((_) => DriverDocumentStatus.approved, verified: true),
    );
    await cubit.load();
    expect(cubit.state, DriverVerification.verified);

    cubit.reset();
    expect(cubit.state, DriverVerification.unknown);
  });

  test('a failed check keeps the last known status', () async {
    final documents = _Documents(
      Ok(_summary((_) => DriverDocumentStatus.pending)),
    );
    final cubit = DriverVerificationCubit(documents);
    addTearDown(cubit.close);
    await cubit.load();

    documents.result = const Err(NetworkFailure());
    await cubit.load();

    expect(cubit.state, DriverVerification.underReview);
  });

  test(
    'syncSummary updates verification immediately when documents change',
    () {
      final cubit = DriverVerificationCubit(
        _Documents(Ok(_summary((_) => DriverDocumentStatus.missing))),
      );
      addTearDown(cubit.close);

      cubit.syncSummary(_summary((_) => DriverDocumentStatus.pending));
      expect(cubit.state, DriverVerification.underReview);

      cubit.syncSummary(
        _summary((_) => DriverDocumentStatus.approved, verified: true),
      );
      expect(cubit.state, DriverVerification.verified);
    },
  );

  test(
    'verified driver with a pending renewal is not reported as all approved',
    () {
      final summary = _summary(
        (type) => type == DriverDocumentType.driverLicense
            ? DriverDocumentStatus.pending
            : DriverDocumentStatus.approved,
        verified: true,
      );

      expect(summary.isComplete, isFalse);
    },
  );
}
