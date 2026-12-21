// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lost_item_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_LostItemReport _$LostItemReportFromJson(Map<String, dynamic> json) =>
    _LostItemReport(
      id: _text(json['id']),
      description: _trimmedText(json['description']),
      status: _status(json['status']),
      driverNote: json['driver_note'] == null
          ? ''
          : _trimmedText(json['driver_note']),
    );
