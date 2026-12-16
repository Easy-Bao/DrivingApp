import 'package:driver/src/features/credits/credits_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('serves the credits page under the driver account', () {
    final routeNames = creditsRoutes.whereType<GoRoute>().map(
      (route) => route.name,
    );

    expect(routeNames, contains(CreditsRoutes.credits));
    expect(const DriverCreditsRoute().location, '/driver/account/credits');
  });
}
