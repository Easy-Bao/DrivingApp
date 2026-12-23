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

  static const maxActiveBookings = 5;

  RideSnapshot? get activeRide => activeRides.firstOrNull;

  bool get isAtBookingCapacity => activeRides.length >= maxActiveBookings;

  bool get hasActiveRide => activeRide != null;
}
