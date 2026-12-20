// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver_document.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DriverDocument _$DriverDocumentFromJson(Map<String, dynamic> json) =>
    _DriverDocument(
      id: _id(json['id']),
      type: _type(_readType(json, 'type')),
      status: DriverDocumentStatusValues.parse(json['status']),
      contentType: _text(_readContentType(json, 'contentType')),
      rejectionReason: _readRejectionReason(json, 'rejectionReason') == null
          ? ''
          : _trimmedText(_readRejectionReason(json, 'rejectionReason')),
      expiresOn: _expiresOn(_readExpiresOn(json, 'expiresOn')),
    );
