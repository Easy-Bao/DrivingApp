// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_counterparty.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RideCounterparty _$RideCounterpartyFromJson(Map<String, dynamic> json) =>
    _RideCounterparty(
      userId: readTrimmedString(_readUserId(json, 'userId')),
      name: readTrimmedString(json['name']),
      phone: readTrimmedString(json['phone']),
      contactAllowed: readIsTrue(json['contact_allowed']),
    );
