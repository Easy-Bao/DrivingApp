import 'package:driver/src/features/performance/performance_routes.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('owns the performance route in the performance feature', () {
    final performanceRouteNames = performanceRoutes.whereType<GoRoute>().map(
      (route) => route.name,
    );
    final profileRouteNames = profileRoutes.whereType<GoRoute>().map(
      (route) => route.name,
    );

    expect(performanceRouteNames, contains(PerformanceRoutes.performance));
    expect(
      const DriverPerformanceRoute().location,
      PerformanceRoutes.fullPerformancePath,
    );
    expect(profileRouteNames, isNot(contains(PerformanceRoutes.performance)));
  });
}
