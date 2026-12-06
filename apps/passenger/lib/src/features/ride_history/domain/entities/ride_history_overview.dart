import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

class const RideHistoryOverview({
  required this.rides,
  required this.weeklyFareAmount,
  required this.weeklyRideCount,
}) {
  final OffsetPage<RideHistory> rides;

  /// Null when the weekly summary could not be loaded; the rides still show.
  final int? weeklyFareAmount;
  final int? weeklyRideCount;
}
