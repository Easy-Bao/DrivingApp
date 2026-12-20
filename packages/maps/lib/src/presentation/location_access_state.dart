import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:maps/src/domain/entities/location_access_state.dart';

part 'location_access_state.freezed.dart';

@freezed
sealed class LocationAccessViewState with _$LocationAccessViewState {
  const factory LocationAccessViewState.checking() = LocationAccessChecking;

  const factory LocationAccessViewState.ready() = LocationAccessReady;

  const factory LocationAccessViewState.unavailable({
    required LocationAccessState accessState,
    String? message,
  }) = LocationAccessUnavailable;
}
