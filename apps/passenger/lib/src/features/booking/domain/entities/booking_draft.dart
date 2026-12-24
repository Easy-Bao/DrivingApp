import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:maps/maps.dart';

part 'booking_draft.freezed.dart';

@freezed
abstract class BookingDraft with _$BookingDraft {
  const factory BookingDraft({
    required Place destination,
    String? pickupAddress,
    @Default(0) int tipAmount,
    @Default('') String notes,
    @Default(1) int passengerCount,
  }) = _BookingDraft;
}
