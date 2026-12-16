import 'package:equatable/equatable.dart';

final class const DriverNotification({
  required this.id,
  required this.title,
  required this.body,
  required this.isRead,
  this.type = '',
  this.createdAt,
}) extends Equatable {
  final int id;
  final String title;
  final String body;
  final bool isRead;
  final String type;
  final DateTime? createdAt;

  DriverNotification markedRead() => DriverNotification(
    id: id,
    title: title,
    body: body,
    isRead: true,
    type: type,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => [id, title, body, isRead, type, createdAt];
}
