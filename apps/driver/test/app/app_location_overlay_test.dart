import 'dart:async';

import 'package:driver/src/app/app.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
    expect(
      driverRouteRequiresLocationAccess(ProfileRoutes.fullVerificationPath),
      isFalse,
    );
    expect(
      driverRouteRequiresLocationAccess(ProfileRoutes.fullDocumentsPath),
      isFalse,
    );
    for (final settingsPath in [
      SettingsRoutes.termsPath,
      SettingsRoutes.privacyPath,
      SettingsRoutes.helpPath,
      SettingsRoutes.changePasswordPath,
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
    final dependencies = AppDependencies(
      preferences: preferences,
      sessionStore: _SignedOutSessionStore(),
    );
    final router = GoRouter(
      initialLocation: AuthRoutes.signinPath,
      routes: [
        GoRoute(
          path: AuthRoutes.signinPath,
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: SettingsRoutes.fullTermsPath,
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: ProfileRoutes.fullDocumentsPath,
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: DashboardRoutes.fullDashboardPath,
          builder: (context, state) => const SizedBox.shrink(),
        ),
      ],
    );
    addTearDown(router.dispose);

    bool overlayEnabled() => tester
        .widget<LocationAccessOverlayScope>(
          find.byType(LocationAccessOverlayScope),
        )
        .enabled;

    await tester.pumpWidget(App(dependencies: dependencies, router: router));
    await tester.pump();
    expect(overlayEnabled(), isFalse);

    router.go(const DriverTermsOfServiceRoute().location);
    await tester.pump();
    await tester.pump();
    expect(overlayEnabled(), isFalse);

    router.go(const DashboardRoute().location);
    await tester.pump();
    await tester.pump();
    expect(overlayEnabled(), isTrue);

    unawaited(router.push<void>(ProfileRoutes.fullDocumentsPath));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(overlayEnabled(), isFalse);

    router.pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(overlayEnabled(), isTrue);

    router.go(const SignInRoute().location);
    await tester.pump();
    await tester.pump();
    expect(overlayEnabled(), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
  });
}
