part of 'ride_history_bloc.dart';

sealed class const RideHistoryEvent() extends Equatable {
  @override
  List<Object?> get props => [];
}

final class const LoadRideHistoryEvent({required this.passengerId})
    extends RideHistoryEvent {
  final String passengerId;

  @override
  List<Object?> get props => [passengerId];
}

final class const RefreshRideHistoryEvent({
  required this.passengerId,
  this.completer,
}) extends RideHistoryEvent {
  final String passengerId;
  final Completer<void>? completer;

  @override
  List<Object?> get props => [passengerId];
}

final class const LoadMoreRideHistoryEvent({required this.passengerId})
    extends RideHistoryEvent {
  final String passengerId;

  @override
  List<Object?> get props => [passengerId];
}

/// Shows only rides with [filter] whose place or booking reference contains
/// [query], fetched from the server.
final class const ChangeRideHistoryQueryEvent({
  required this.passengerId,
  required this.filter,
  this.query = '',
}) extends RideHistoryEvent {
  final String passengerId;
  final RideHistoryFilter filter;
  final String query;

  @override
  List<Object?> get props => [passengerId, filter, query];
}

final class const _RideHistorySessionChanged() extends RideHistoryEvent;
