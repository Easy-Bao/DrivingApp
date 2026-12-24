import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:maps/maps.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_discount.dart';

part 'bid_session_trip.freezed.dart';

@freezed
abstract class BidSessionTrip with _$BidSessionTrip {
  const factory BidSessionTrip({
    required double fare,
    required Place destination,
    required String distance,
    required String duration,
    String? pickupAddress,
    @Default('') String passengerNote,
    @Default(FareDiscount.none) FareDiscount fareDiscount,
    @Default(1) int passengerCount,
  }) = _BidSessionTrip;
}
