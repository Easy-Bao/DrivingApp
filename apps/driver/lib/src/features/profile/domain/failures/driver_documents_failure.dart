import 'package:foundation/foundation.dart';

final class DriverDocumentsFailure extends BusinessRuleFailure {
  const DriverDocumentsFailure._(super.message);

  static const DriverDocumentsFailure photoRequired = DriverDocumentsFailure._(
    'Add your profile photo to go online.',
  );

  static const DriverDocumentsFailure documentsRequired =
      DriverDocumentsFailure._('Upload your missing documents to go online.');

  static const DriverDocumentsFailure inReview = DriverDocumentsFailure._(
    'Your documents are under review. You can go online once they are approved.',
  );

  static DriverDocumentsFailure? fromCode(Object? code) => switch (code) {
    'profile_photo_required' => photoRequired,
    'driver_documents_required' => documentsRequired,
    'driver_documents_in_review' => inReview,
    _ => null,
  };
}
