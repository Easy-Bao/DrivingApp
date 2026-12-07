import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:passenger/src/features/profile/profile_routes.dart';
import 'package:passenger/src/features/settings/settings_routes.dart';

void main() {
  test('registers profile info and the security, help and legal routes', () {
    final profileRouteNames = profileRoutes
        .whereType<GoRoute>()
        .map((route) => route.name)
        .toList();
    final settingsRouteNames = settingsRoutes
        .whereType<GoRoute>()
        .map((route) => route.name)
        .toList();

    expect(profileRouteNames, [ProfileRoutes.profileInfo]);
    expect(settingsRouteNames, [
      SettingsRoutes.terms,
      SettingsRoutes.privacy,
      SettingsRoutes.help,
      SettingsRoutes.changePassword,
      SettingsRoutes.deleteAccount,
    ]);
  });
}
