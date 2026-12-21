part of 'ride_history_bloc.dart';

@freezed
sealed class RideHistoryEvent with _$RideHistoryEvent {
  const factory RideHistoryEvent.load({required String passengerId}) =
      LoadRideHistoryEvent;

  const factory RideHistoryEvent.refresh({
    required String passengerId,
    Completer<void>? completer,
  }) = RefreshRideHistoryEvent;

  const factory RideHistoryEvent.loadMore({required String passengerId}) =
      LoadMoreRideHistoryEvent;

  const factory RideHistoryEvent.changeFilter({
    required String passengerId,
    required RideHistoryFilter filter,
  }) = ChangeRideHistoryFilterEvent;

  const factory RideHistoryEvent._sessionChanged() = _RideHistorySessionChanged;
}
