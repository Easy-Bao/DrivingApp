import 'package:equatable/equatable.dart';
import 'package:maps/maps.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_discount.dart';

class const BidSessionTrip({
  required this.fare,
  required this.destination,
  required this.distance,
  required this.duration,
  this.pickupAddress,
  this.passengerNote = '',
  this.fareDiscount = FareDiscount.none,
}) extends Equatable {
  final double fare;
  final Place destination;
  final String distance;
  final String duration;
  final String? pickupAddress;
  final String passengerNote;
  final FareDiscount fareDiscount;

  @override
  List<Object?> get props => [
    fare,
    destination,
    distance,
    duration,
    pickupAddress,
    passengerNote,
    fareDiscount,
  ];
}
