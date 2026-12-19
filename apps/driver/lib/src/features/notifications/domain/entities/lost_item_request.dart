import 'package:equatable/equatable.dart';

final class const LostItemRequest({
  required this.id,
  required this.description,
  this.pickupName = '',
  this.dropoffName = '',
  this.completedAt,
  this.createdAt,
}) extends Equatable {
  final int id;
  final String description;
  final String pickupName;
  final String dropoffName;
  final DateTime? completedAt;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    id,
    description,
    pickupName,
    dropoffName,
    completedAt,
    createdAt,
  ];
}
