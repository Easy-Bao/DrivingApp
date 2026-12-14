import 'package:equatable/equatable.dart';

class AccountSnapshot extends Equatable {
  const AccountSnapshot({
    this.name = '',
    this.phone = '',
    this.email = '',
    this.vehicleType = '',
    this.plateNumber = '',
    this.ratingLabel = '—',
    this.totalTrips = 0,
    this.completedTrips = 0,
    this.lifetimeEarnings = 0,
    this.averageRating = 0,
  });

  final String name;
  final String phone;
  final String email;
  final String vehicleType;
  final String plateNumber;
  final String ratingLabel;
  final int totalTrips;
  final int completedTrips;
  final double lifetimeEarnings;
  final double averageRating;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  bool get isEmpty =>
      name.trim().isEmpty && phone.trim().isEmpty && email.trim().isEmpty;

  @override
  List<Object?> get props => [
    name,
    phone,
    email,
    vehicleType,
    plateNumber,
    ratingLabel,
    totalTrips,
    completedTrips,
    lifetimeEarnings,
    averageRating,
  ];
}
