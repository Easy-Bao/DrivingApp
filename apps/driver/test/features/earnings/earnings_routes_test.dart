import 'package:driver/src/app/navigation/shell_routes.dart';
import 'package:driver/src/features/earnings/earnings_routes.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('owns the earnings shell route in the earnings feature', () {
    final shellRouteNames = driverShellRoutes
        .whereType<StatefulShellRoute>()
        .expand((shell) => shell.branches)
        .expand((branch) => branch.routes)
        .whereType<GoRoute>()
        .map((route) => route.name);
    final profileRouteNames = profileRoutes.whereType<GoRoute>().map(
      (route) => route.name,
    );

    expect(shellRouteNames, contains(EarningsRoutes.earnings));
    expect(const EarningsRoute().location, EarningsRoutes.fullEarningsPath);
    expect(profileRouteNames, isNot(contains(EarningsRoutes.earnings)));
  });
}
