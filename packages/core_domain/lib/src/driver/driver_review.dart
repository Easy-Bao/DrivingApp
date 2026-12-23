import 'package:core_domain/src/internal/json_parsing.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'driver_review.freezed.dart';
part 'driver_review.g.dart';

@freezed
abstract class DriverReview with _$DriverReview {
  const factory DriverReview({
    @Default('Passenger')
    @JsonKey(readValue: _readPassengerName)
    String passengerName,
    @Default('') @JsonKey(readValue: _readComment) String comment,
    @Default(0) @JsonKey(readValue: _readRating) double rating,
    @JsonKey(readValue: _readCreatedAt) DateTime? createdAt,
  }) = _DriverReview;

  const DriverReview._();

  factory DriverReview.fromJson(Map<String, dynamic> json) =>
      _$DriverReviewFromJson(json);

  bool get hasValidRating => rating > 0 && rating <= 5;

  String get displayDate {
    final date = createdAt;
    return date == null
        ? ''
        : '${_months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

Object? _readPassengerName(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const ['passenger_name', 'passengerName']);

Object? _readComment(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const ['comment', 'feedback', 'message']);

Object? _readRating(Map<dynamic, dynamic> json, String _) =>
    readNullableDouble(json['rating']);

Object? _readCreatedAt(Map<dynamic, dynamic> json, String _) {
  final value = readFirstTrimmedNonEmpty(json, const [
    'created_at',
    'createdAt',
  ]);
  return value == null || DateTime.tryParse(value) == null ? null : value;
}
