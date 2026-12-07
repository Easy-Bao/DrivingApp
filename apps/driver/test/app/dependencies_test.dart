import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/telemetry/location_spool.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class TestSessionStore extends SessionStore {
  bool sessionCleared = false;
  String? activeRideId;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<String?> readActiveRideId() async => activeRideId;

  @override
  Future<void> clearActiveRideId() async {
    activeRideId = null;
    await notifyActiveRideCleared();
  }

  @override
  Future<void> clearSession() async => sessionCleared = true;
}

void main() {
  test('routes to sign-in when the refresh session expires', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    final session = TestSessionStore();
    await dotenv.load(fileName: '.env', isOptional: true);

    final router = GoRouter(
      initialLocation: DashboardRoutes.fullDashboardPath,
      routes: [
        GoRoute(
          name: AuthRoutes.signin,
          path: AuthRoutes.signinPath,
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          name: DashboardRoutes.dashboard,
          path: DashboardRoutes.fullDashboardPath,
          builder: (context, state) => const SizedBox.shrink(),
        ),
      ],
    );
    addTearDown(router.dispose);

    final dependencies = AppDependencies(
      preferences: preferences,
      sessionStore: session,
      onSessionExpiredRedirect: () {
        if (router.routerDelegate.currentConfiguration.uri.path ==
            AuthRoutes.signinPath) {
          return;
        }
        router.goNamed(
          AuthRoutes.signin,
          queryParameters: const {'expired': '1'},
        );
      },
    );

    expect(
      dependencies.locationAccessRepository,
      isA<LocationAccessRepository>(),
    );
    expect(dependencies.locationAccessCubit, isA<LocationAccessCubit>());
    expect(
      identical(dependencies.auth.repository, dependencies.auth.repository),
      isTrue,
    );
    expect(
      identical(
        dependencies.dashboard.dashboardCubit,
        dependencies.dashboard.dashboardCubit,
      ),
      isTrue,
    );

    final signInA = dependencies.auth.createSignInBloc();
    final signInB = dependencies.auth.createSignInBloc();
    addTearDown(() async {
      await signInA.close();
      await signInB.close();
    });
    expect(identical(signInA, signInB), isFalse);

    final spool = dependencies.locationSpool;
    await spool.enqueue(
      LocationPoint(
        latitude: 7.1,
        longitude: 123.4,
        observedAt: DateTime.utc(2026, 11, 25),
      ),
    );

    var sessionStateResets = 0;
    dependencies.sessionStateReset.add(() => sessionStateResets++);

    await dependencies.tokenProvider.refreshAccessToken();

    expect(sessionStateResets, 1);
    final flushed = <LocationPoint>[];
    await spool.flush((point) async {
      flushed.add(point);
      return true;
    });
    expect(flushed, isEmpty);
    expect(session.sessionCleared, isTrue);
    expect(
      router.routeInformationProvider.value.uri.path,
      AuthRoutes.signinPath,
    );
    expect(
      router.routeInformationProvider.value.uri.queryParameters['expired'],
      '1',
    );

    session
      ..sessionCleared = false
      ..activeRideId = 'ride-123';
    router.go(DashboardRoutes.fullDashboardPath);
    await Future<void>.delayed(Duration.zero);

    final provider = dependencies.tokenProvider;
    await provider.refreshAccessToken();

    expect(provider.isDeferredExpiryPending, isTrue);
    expect(session.sessionCleared, isFalse);

    await session.clearActiveRideId();

    expect(provider.isDeferredExpiryPending, isFalse);
    expect(session.sessionCleared, isTrue);
    expect(
      router.routeInformationProvider.value.uri.path,
      AuthRoutes.signinPath,
    );
    expect(
      router.routeInformationProvider.value.uri.queryParameters['expired'],
      '1',
    );
  });
}
