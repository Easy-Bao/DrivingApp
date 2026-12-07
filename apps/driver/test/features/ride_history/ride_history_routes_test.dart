import 'package:driver/src/app/navigation/shell_routes.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:driver/src/features/ride_history/ride_history_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('owns the ride history shell and detail routes', () {
    final shellRouteNames = driverShellRoutes
        .whereType<StatefulShellRoute>()
        .expand((shell) => shell.branches)
        .expand((branch) => branch.routes)
        .whereType<GoRoute>()
        .map((route) => route.name);
    final detailRouteNames = rideHistoryRoutes.whereType<GoRoute>().map(
      (route) => route.name,
    );
    final profileRouteNames = profileRoutes.whereType<GoRoute>().map(
      (route) => route.name,
    );

    expect(shellRouteNames, contains(RideHistoryRoutes.tripHistory));
    expect(detailRouteNames, contains(RideHistoryRoutes.tripDetail));
    expect(
      const TripHistoryRoute().location,
      RideHistoryRoutes.fullTripHistoryPath,
    );
    expect(
      const TripDetailRoute(rideId: 'ride-123').location,
      '/driver/trips/ride-123',
    );
    expect(profileRouteNames, isNot(contains(RideHistoryRoutes.tripHistory)));
    expect(profileRouteNames, isNot(contains(RideHistoryRoutes.tripDetail)));
  });
}
