import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'booking_offer.freezed.dart';
part 'booking_offer.g.dart';

@freezed
abstract class BookingOffer with _$BookingOffer {
  const factory BookingOffer({
    @JsonKey(readValue: _readOfferId, fromJson: _trimmedText)
    required String offerId,
    @JsonKey(name: 'session_id', fromJson: _trimmedText)
    required String sessionId,
    @JsonKey(name: 'driver_id', fromJson: _trimmedText)
    required String driverId,
    @JsonKey(name: 'driver_name', fromJson: _trimmedText)
    required String driverName,
    @JsonKey(name: 'vehicle_type', fromJson: _trimmedText)
    required String vehicleType,
    @JsonKey(name: 'plate_number', fromJson: _trimmedText)
    required String plateNumber,
    @JsonKey(fromJson: _status) required String status,
    @JsonKey(name: 'proposed_fare', fromJson: _roundedFare)
    required int proposedFareAmount,
    @JsonKey(name: 'driver_rating', fromJson: SafeParse.toNullableDouble)
    double? driverRating,
  }) = _BookingOffer;

  const BookingOffer._();

  factory BookingOffer.fromJson(Map<String, dynamic> json) =>
      _$BookingOfferFromJson(json);

  static BookingOffer? tryParse(Map<String, dynamic> json) {
    final fare = SafeParse.toNullableDouble(json['proposed_fare']);
    if (fare == null || fare <= 0) return null;
    final offer = BookingOffer.fromJson(json);
    if (offer.offerId.isEmpty ||
        offer.sessionId.isEmpty ||
        offer.driverId.isEmpty) {
      return null;
    }
    return offer;
  }

  double get proposedFare => proposedFareAmount / 100;
  String get ratingLabel => driverRating?.toStringAsFixed(1) ?? '—';

  String get displayDriverName => driverName.isEmpty ? 'Driver' : driverName;

  String get displayVehicleType =>
      vehicleType.isEmpty ? 'Vehicle details unavailable' : vehicleType;

  String get displayPlateNumber => plateNumber.isEmpty ? '—' : plateNumber;

  String get vehicleSummary {
    final details = [
      vehicleType,
      plateNumber,
    ].where((value) => value.isNotEmpty).toList(growable: false);
    return details.isEmpty
        ? 'Vehicle details unavailable'
        : details.join(' • ');
  }
}

Object? _readOfferId(Map<dynamic, dynamic> json, String _) =>
    json['id'] ?? json['offer_id'];

String _trimmedText(Object? value) => SafeParse.toStringValue(value).trim();

String _status(Object? value) => SafeParse.toStringValue(value, 'pending');

int _roundedFare(Object? value) =>
    SafeParse.toNullableDouble(value)?.round() ?? 0;
