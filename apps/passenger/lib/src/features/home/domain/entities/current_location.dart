import 'package:freezed_annotation/freezed_annotation.dart';

part 'current_location.freezed.dart';

@freezed
abstract class CurrentLocation with _$CurrentLocation {
  const factory CurrentLocation({
    required double latitude,
    required double longitude,
  }) = _CurrentLocation;
}
