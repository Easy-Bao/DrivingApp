import 'package:driver/src/app/app.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:maps/maps.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _SignedOutSessionStore extends SessionStore {
  @override
  Future<String?> readToken() async => null;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<String?> readActiveRideId() async => null;
}

void main() {
  test('only signed-in driver screens require location access', () {
    expect(driverRouteRequiresLocationAccess(AuthRoutes.signinPath), isFalse);
    expect(driverRouteRequiresLocationAccess('/driver/dashboard'), isTrue);
    for (final settingsPath in [
      SettingsRoutes.termsPath,
      SettingsRoutes.privacyPath,
      SettingsRoutes.helpPath,
      SettingsRoutes.changePasswordPath,
      SettingsRoutes.deleteAccountPath,
    ]) {
      expect(
        driverRouteRequiresLocationAccess('/driver/$settingsPath'),
        isFalse,
        reason: settingsPath,
      );
    }
  });

  testWidgets('the location overlay follows navigation', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    await dotenv.load(fileName: '.env', isOptional: true);
    await Modular.configure(
      appModule: AppDependencies(
        preferences: preferences,
        sessionService: _SignedOutSessionStore(),
      ),
      initialRoute: AuthRoutes.signinPath,
      debugLogDiagnostics: false,
      debugLogDiagnosticsGoRouter: false,
      debugLogEventBus: false,
    );

    bool overlayEnabled() => tester
        .widget<LocationAccessOverlayScope>(
          find.byType(LocationAccessOverlayScope),
        )
        .enabled;

    await tester.pumpWidget(const App());
    await tester.pump();
    expect(overlayEnabled(), isFalse);

    Modular.routerConfig.go('/driver/${SettingsRoutes.termsPath}');
    await tester.pump();
    await tester.pump();
    expect(overlayEnabled(), isFalse);

    Modular.routerConfig.go('/driver/dashboard');
    await tester.pump();
    await tester.pump();
    expect(overlayEnabled(), isTrue);

    Modular.routerConfig.go(AuthRoutes.signinPath);
    await tester.pump();
    await tester.pump();
    expect(overlayEnabled(), isFalse);

    // Let route transitions and startup checks finish before teardown.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
  });
}
