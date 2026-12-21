import 'package:core_domain/src/internal/json_parsing.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'ride_counterparty.freezed.dart';
part 'ride_counterparty.g.dart';

@freezed
abstract class RideCounterparty with _$RideCounterparty {
  const factory RideCounterparty({
    @JsonKey(readValue: _readUserId, fromJson: readTrimmedString)
    required String userId,
    @JsonKey(fromJson: readTrimmedString) required String name,
    @JsonKey(fromJson: readTrimmedString) required String phone,
    @JsonKey(name: 'contact_allowed', fromJson: readIsTrue)
    required bool contactAllowed,
  }) = _RideCounterparty;

  factory RideCounterparty.fromJson(Map<String, dynamic> json) =>
      _$RideCounterpartyFromJson(json);
}

Object? _readUserId(Map<dynamic, dynamic> json, String _) =>
    json['user_id'] ?? json['userId'];
