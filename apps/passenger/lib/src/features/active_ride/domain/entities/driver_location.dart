import 'package:freezed_annotation/freezed_annotation.dart';

part 'driver_location.freezed.dart';

@freezed
abstract class DriverLocation with _$DriverLocation {
  const factory DriverLocation({
    required double latitude,
    required double longitude,
    DateTime? observedAt,
  }) = _DriverLocation;
}
