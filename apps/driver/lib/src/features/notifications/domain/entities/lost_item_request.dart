import 'package:freezed_annotation/freezed_annotation.dart';

part 'lost_item_request.freezed.dart';

@freezed
abstract class LostItemRequest with _$LostItemRequest {
  const factory LostItemRequest({
    required int id,
    required String description,
    @Default('') String pickupName,
    @Default('') String dropoffName,
    DateTime? completedAt,
    DateTime? createdAt,
  }) = _LostItemRequest;
}
