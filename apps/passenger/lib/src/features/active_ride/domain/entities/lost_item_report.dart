import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'lost_item_report.freezed.dart';
part 'lost_item_report.g.dart';

enum LostItemStatus { pending, found, notFound }

@freezed
abstract class LostItemReport with _$LostItemReport {
  const factory LostItemReport({
    @JsonKey(fromJson: _text) required String id,
    @JsonKey(fromJson: _trimmedText) required String description,
    @JsonKey(fromJson: _status) required LostItemStatus status,
    @Default('')
    @JsonKey(name: 'driver_note', fromJson: _trimmedText)
    String driverNote,
  }) = _LostItemReport;

  factory LostItemReport.fromJson(Map<String, dynamic> json) =>
      _$LostItemReportFromJson(json);
}

String _text(Object? value) => SafeParse.toStringValue(value);

String _trimmedText(Object? value) => _text(value).trim();

LostItemStatus _status(Object? value) => switch (_text(value).toLowerCase()) {
  'found' => LostItemStatus.found,
  'not_found' => LostItemStatus.notFound,
  _ => LostItemStatus.pending,
};
