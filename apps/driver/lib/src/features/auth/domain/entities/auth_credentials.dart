import 'package:equatable/equatable.dart';
import 'package:foundation/foundation.dart';

final class const AuthCredentials({
  required final String driverId,
  required final String driverName,
  required final String driverEmail,
  required final String vehicleType,
  required final String plateNumber,
  required final double rating,
}) extends Equatable {
  factory fromJson(Map<String, dynamic> json) {
    return AuthCredentials(
      driverId: SafeParse.toStringValue(json['driverId'] ?? json['id']),
      driverName: SafeParse.toStringValue(json['driverName'] ?? json['name']),
      driverEmail: SafeParse.toStringValue(
        json['driverEmail'] ?? json['email'],
      ),
      vehicleType: SafeParse.toStringValue(
        json['vehicleType'],
        'Unknown vehicle',
      ),
      plateNumber: SafeParse.toStringValue(
        json['plateNumber'],
        'No plate number',
      ),
      rating: SafeParse.toDouble(json['rating']),
    );
  }

  String get accountId => driverId;

  Map<String, dynamic> toJson() {
    return {
      'driverId': driverId,
      'driverName': driverName,
      'driverEmail': driverEmail,
      'vehicleType': vehicleType,
      'plateNumber': plateNumber,
      'rating': rating,
    };
  }

  @override
  bool get stringify => false;

  @override
  List<Object?> get props => [
    driverId,
    driverName,
    driverEmail,
    vehicleType,
    plateNumber,
    rating,
  ];
}
