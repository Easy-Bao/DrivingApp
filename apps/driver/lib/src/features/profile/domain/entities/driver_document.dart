import 'package:freezed_annotation/freezed_annotation.dart';

part 'driver_document.freezed.dart';
part 'driver_document.g.dart';

enum DriverDocumentType {
  driverLicense,
  vehicleRegistration,
  vehiclePhoto,
  facePhoto;

  bool get isPictureOnly => this == vehiclePhoto || this == facePhoto;
}

extension DriverDocumentTypeValues on DriverDocumentType {
  String get apiValue => switch (this) {
    DriverDocumentType.driverLicense => 'driver_license',
    DriverDocumentType.vehicleRegistration => 'vehicle_registration',
    DriverDocumentType.vehiclePhoto => 'vehicle_photo',
    DriverDocumentType.facePhoto => 'face_photo',
  };

  String get label => switch (this) {
    DriverDocumentType.driverLicense => 'Driver license',
    DriverDocumentType.vehicleRegistration => 'Vehicle papers',
    DriverDocumentType.vehiclePhoto => 'Vehicle photo',
    DriverDocumentType.facePhoto => 'Face photo',
  };

  String get photoLabel =>
      isPictureOnly ? label.toLowerCase() : '${label.toLowerCase()} photo';

  List<String> get photoTips => switch (this) {
    DriverDocumentType.driverLicense => const [
      'Show the front of the card with all four corners.',
      'Make sure every line is sharp and free of glare.',
      'The name must match your account.',
    ],
    DriverDocumentType.vehicleRegistration => const [
      'Show the full page of your OR/CR.',
      'Lay it flat in good light so every line is readable.',
      'The plate number must match your vehicle.',
    ],
    DriverDocumentType.vehiclePhoto => const [
      'Show the whole vehicle in daylight.',
      'Stand where the plate number is easy to read.',
      'Keep people out of the photo.',
    ],
    DriverDocumentType.facePhoto => const [
      'Look straight at the front camera in good light.',
      'Take off sunglasses, caps and masks.',
      'Keep your whole face in the photo, with nobody else.',
    ],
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
    DriverDocumentStatus.missing => 'Not sent yet',
    DriverDocumentStatus.pending => 'In review',
    DriverDocumentStatus.approved => 'Approved',
    DriverDocumentStatus.rejected => 'Needs a new photo',
  };

  static DriverDocumentStatus parse(Object? value) =>
      switch ('${value ?? ''}'.trim().toLowerCase()) {
        'approved' => DriverDocumentStatus.approved,
        'rejected' => DriverDocumentStatus.rejected,
        _ => DriverDocumentStatus.pending,
      };
}

@freezed
abstract class DriverDocument with _$DriverDocument {
  const factory DriverDocument({
    @JsonKey(fromJson: _id) required int id,
    @JsonKey(readValue: _readType, fromJson: _type)
    required DriverDocumentType type,
    @JsonKey(fromJson: DriverDocumentStatusValues.parse)
    required DriverDocumentStatus status,
    @JsonKey(readValue: _readContentType, fromJson: _text)
    required String contentType,
    @Default('')
    @JsonKey(readValue: _readRejectionReason, fromJson: _trimmedText)
    String rejectionReason,
    @JsonKey(readValue: _readExpiresOn, fromJson: _expiresOn) String? expiresOn,
  }) = _DriverDocument;

  const DriverDocument._();

  static const _renewalDays = 14;

  static const reviewTime = 'Reviews usually take 1–3 days.';

  factory DriverDocument.fromJson(Map<String, dynamic> json) =>
      _$DriverDocumentFromJson(json);

  static DriverDocument? tryFromJson(Map<String, dynamic> json) =>
      DriverDocumentTypeValues.fromApiValue(_readType(json, '')) == null
      ? null
      : DriverDocument.fromJson(json);

  bool get isPhoto => contentType != 'application/pdf';

  bool get isExpired =>
      status == DriverDocumentStatus.approved && (daysUntilExpiry() ?? 0) < 0;

  bool get isRenewable =>
      (daysUntilExpiry() ?? _renewalDays + 1) <= _renewalDays;

  int? daysUntilExpiry({DateTime? now}) {
    final raw = expiresOn?.trim() ?? '';
    if (raw.isEmpty) return null;
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    final target = DateTime.utc(year, month, day);
    if (target.year != year || target.month != month || target.day != day) {
      return null;
    }
    final clock = (now ?? DateTime.now()).toUtc();
    final today = DateTime.utc(clock.year, clock.month, clock.day);
    return target.difference(today).inDays;
  }
}

Object? _readType(Map<dynamic, dynamic> json, String _) =>
    json['document_type'] ?? json['documentType'];

Object? _readContentType(Map<dynamic, dynamic> json, String _) =>
    json['content_type'] ?? json['contentType'];

Object? _readRejectionReason(Map<dynamic, dynamic> json, String _) =>
    json['rejection_reason'] ?? json['rejectionReason'];

Object? _readExpiresOn(Map<dynamic, dynamic> json, String _) =>
    json['expires_on'] ?? json['expiresOn'];

int _id(Object? value) => int.tryParse('${value ?? 0}') ?? 0;

DriverDocumentType _type(Object? value) =>
    DriverDocumentTypeValues.fromApiValue(value)!;

String _text(Object? value) => '${value ?? ''}';

String _trimmedText(Object? value) => _text(value).trim();

String? _expiresOn(Object? value) {
  final trimmed = _trimmedText(value);
  return trimmed.isEmpty ? null : trimmed;
}

@freezed
abstract class DriverDocumentSummary with _$DriverDocumentSummary {
  const factory DriverDocumentSummary(
    Map<DriverDocumentType, DriverDocument> latest, {
    @Default(false) bool verified,
    @Default(false) bool canGoOnline,
  }) = _DriverDocumentSummary;

  const DriverDocumentSummary._();

  factory DriverDocumentSummary.fromDocuments(
    Iterable<DriverDocument> items, {
    bool verified = false,
    bool? canGoOnline,
  }) {
    final latest = <DriverDocumentType, DriverDocument>{};
    for (final document in items) {
      latest.putIfAbsent(document.type, () => document);
    }
    return DriverDocumentSummary(
      Map.unmodifiable(latest),
      verified: verified,
      canGoOnline: canGoOnline ?? verified,
    );
  }

  DriverDocumentStatus statusOf(DriverDocumentType type) =>
      latest[type]?.status ?? DriverDocumentStatus.missing;

  bool needsPhoto(DriverDocumentType type) => switch (statusOf(type)) {
    DriverDocumentStatus.missing || DriverDocumentStatus.rejected => true,
    DriverDocumentStatus.approved => latest[type]!.isExpired,
    DriverDocumentStatus.pending => false,
  };

  bool canSend(DriverDocumentType type) =>
      !verified ||
      statusOf(type) != DriverDocumentStatus.approved ||
      latest[type]!.isRenewable;

  int get sentCount => DriverDocumentType.values.length - needed.length;

  DriverDocumentType? get nextNeeded => needed.firstOrNull;

  List<DriverDocumentType> get needed =>
      DriverDocumentType.values.where(needsPhoto).toList(growable: false);

  int get approvedCount => DriverDocumentType.values
      .where(
        (type) =>
            statusOf(type) == DriverDocumentStatus.approved &&
            !needsPhoto(type),
      )
      .length;

  bool get hasPendingOrRejected => DriverDocumentType.values.any(
    (type) => switch (statusOf(type)) {
      DriverDocumentStatus.pending || DriverDocumentStatus.rejected => true,
      DriverDocumentStatus.missing || DriverDocumentStatus.approved => false,
    },
  );

  bool get isComplete =>
      approvedCount == DriverDocumentType.values.length ||
      (verified && !hasPendingOrRejected && !needsFacePhoto);

  bool get needsUpload => !verified && nextNeeded != null;

  bool get needsFacePhoto => needsPhoto(DriverDocumentType.facePhoto);

  bool get isUnderReview => !verified && !needsUpload;

  DriverDocumentSummary withUpload(DriverDocument document) =>
      DriverDocumentSummary(
        Map.unmodifiable(<DriverDocumentType, DriverDocument>{
          ...latest,
          document.type: document,
        }),
        verified: verified,
        canGoOnline: canGoOnline,
      );
}
