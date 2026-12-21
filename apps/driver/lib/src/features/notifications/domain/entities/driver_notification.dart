import 'package:freezed_annotation/freezed_annotation.dart';

part 'driver_notification.freezed.dart';

@freezed
abstract class DriverNotification with _$DriverNotification {
  const factory DriverNotification({
    required int id,
    required String title,
    required String body,
    required bool isRead,
    @Default('') String type,
    DateTime? createdAt,
  }) = _DriverNotification;

  const DriverNotification._();

  DriverNotification markedRead() => copyWith(isRead: true);
}
