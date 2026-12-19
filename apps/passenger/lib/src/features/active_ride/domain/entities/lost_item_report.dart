import 'package:equatable/equatable.dart';
import 'package:foundation/foundation.dart';

enum LostItemStatus { pending, found, notFound }

class const LostItemReport({
  required this.id,
  required this.description,
  required this.status,
  this.driverNote = '',
}) extends Equatable {
  factory LostItemReport.fromJson(Map<String, dynamic> json) => LostItemReport(
    id: SafeParse.toStringValue(json['id']),
    description: SafeParse.toStringValue(json['description']).trim(),
    status: switch (SafeParse.toStringValue(json['status']).toLowerCase()) {
      'found' => LostItemStatus.found,
      'not_found' => LostItemStatus.notFound,
      _ => LostItemStatus.pending,
    },
    driverNote: SafeParse.toStringValue(json['driver_note']).trim(),
  );

  final String id;
  final String description;
  final LostItemStatus status;
  final String driverNote;

  @override
  List<Object?> get props => [id, description, status, driverNote];
}
