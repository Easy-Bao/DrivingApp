import 'package:core_domain/core_domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'dashboard_state.freezed.dart';

@freezed
abstract class DashboardState with _$DashboardState {
  const factory DashboardState({
    @Default(false) bool isOnline,
    @Default(false) bool isLoadingStats,
    @Default(false) bool hasLoadedStats,
    @Default(0.0) double earnings,
    @Default(0) int completedTrips,
    String? errorMessage,
    String? statsErrorMessage,
    String? vehicleType,
    @Default(<RideSnapshot>[]) List<RideSnapshot> activeRides,
    @Default(<Map<String, dynamic>>[]) List<Map<String, dynamic>> activeBids,
    @Default(<Map<String, dynamic>>[])
    List<Map<String, dynamic>> submittedOffers,
    @Default(false) bool isLoadingDispatch,
  }) = _DashboardState;

  const DashboardState._();

  RideSnapshot? get activeRide => activeRides.firstOrNull;

  int get peopleOnBoard =>
      activeRides.fold(0, (people, ride) => people + ride.passengerCount);

  int get seatsLeft => seatsLeftAfter(peopleOnBoard);

  bool get isAtBookingCapacity => seatsLeft == 0;

  bool canSeat(Map<String, dynamic> request) =>
      passengerCountOrOne(request['passenger_count']) <= seatsLeft;

  bool get hasActiveRide => activeRide != null;
}
