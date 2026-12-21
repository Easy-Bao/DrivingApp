part of 'live_map_bloc.dart';

@freezed
sealed class LiveMapState with _$LiveMapState {
  const factory LiveMapState.initial() = LiveMapInitial;

  const factory LiveMapState.ready(double currentLat, double currentLng) =
      LiveMapReady;
}
