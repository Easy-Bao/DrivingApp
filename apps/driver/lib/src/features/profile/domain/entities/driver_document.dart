import 'package:equatable/equatable.dart';

enum DriverDocumentType {
  driverLicense,
  vehicleRegistration,
  vehicleInsurance,
  governmentId,
}

extension DriverDocumentTypeValues on DriverDocumentType {
  String get apiValue => switch (this) {
    DriverDocumentType.driverLicense => 'driver_license',
    DriverDocumentType.vehicleRegistration => 'vehicle_registration',
    DriverDocumentType.vehicleInsurance => 'vehicle_insurance',
    DriverDocumentType.governmentId => 'government_id',
  };

  String get label => switch (this) {
    DriverDocumentType.driverLicense => 'Driver license',
    DriverDocumentType.vehicleRegistration => 'Vehicle registration',
    DriverDocumentType.vehicleInsurance => 'Vehicle insurance',
    DriverDocumentType.governmentId => 'Government ID',
  };

  static DriverDocumentType? fromApiValue(Object? value) {
    for (final type in DriverDocumentType.values) {
      if (type.apiValue == value) return type;
    }
    return null;
  }
}

enum DriverDocumentStatus { missing, pending, approved, rejected }

extension DriverDocumentStatusValues on DriverDocumentStatus {
  String get label => switch (this) {
    DriverDocumentStatus.missing => 'Not submitted',
    DriverDocumentStatus.pending => 'Pending review',
    DriverDocumentStatus.approved => 'Approved',
    DriverDocumentStatus.rejected => 'Needs resubmission',
  };

  static DriverDocumentStatus parse(Object? value) =>
      switch ('${value ?? ''}'.trim().toLowerCase()) {
        'approved' => DriverDocumentStatus.approved,
        'rejected' => DriverDocumentStatus.rejected,
        _ => DriverDocumentStatus.pending,
      };
}

class const DriverDocument({
  required this.id,
  required this.type,
  required this.status,
  required this.contentType,
}) extends Equatable {
  final int id;
  final DriverDocumentType type;
  final DriverDocumentStatus status;
  final String contentType;

  static DriverDocument? tryFromJson(Map<String, dynamic> json) {
    final type = DriverDocumentTypeValues.fromApiValue(
      json['document_type'] ?? json['documentType'],
    );
    if (type == null) return null;
    return DriverDocument(
      id: int.tryParse('${json['id'] ?? 0}') ?? 0,
      type: type,
      status: DriverDocumentStatusValues.parse(json['status']),
      contentType: '${json['content_type'] ?? json['contentType'] ?? ''}',
    );
  }

  @override
  List<Object> get props => [id, type, status, contentType];
}

/// Latest review state of every document a driver must have approved before
/// the account is verified. The server lists uploads newest first, so the
/// first entry seen per type wins.
class const DriverDocumentSummary(this.latest) extends Equatable {
  final Map<DriverDocumentType, DriverDocument> latest;

  factory DriverDocumentSummary.fromDocuments(Iterable<DriverDocument> items) {
    final latest = <DriverDocumentType, DriverDocument>{};
    for (final document in items) {
      latest.putIfAbsent(document.type, () => document);
    }
    return DriverDocumentSummary(Map.unmodifiable(latest));
  }

  DriverDocumentStatus statusOf(DriverDocumentType type) =>
      latest[type]?.status ?? DriverDocumentStatus.missing;

  int get approvedCount => DriverDocumentType.values
      .where((type) => statusOf(type) == DriverDocumentStatus.approved)
      .length;

  bool get isComplete => approvedCount == DriverDocumentType.values.length;

  DriverDocumentSummary withUpload(DriverDocument document) =>
      DriverDocumentSummary(
        Map.unmodifiable(<DriverDocumentType, DriverDocument>{
          ...latest,
          document.type: document,
        }),
      );

  @override
  List<Object> get props => [latest];
}
