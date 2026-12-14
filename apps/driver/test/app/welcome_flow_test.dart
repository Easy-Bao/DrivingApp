import 'package:driver/src/app/app.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/launch/launch_splash_overlay.dart';
import 'package:driver/src/core/brand/brand_mark.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/session/storage_keys.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _welcomeTitle = 'Drive with EasyRide';

class _SignedOutSessionStore extends SessionStore {
  @override
  Future<String?> readToken() async => null;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<String?> readActiveRideId() async => null;
}

final class _Harness {
  _Harness(this.dependencies, this.router);

  final AppDependencies dependencies;
  final GoRouter router;
}

Future<_Harness> _harness(
  WidgetTester tester, {
  bool welcomeSeen = false,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  SharedPreferences.setMockInitialValues(<String, Object>{
    if (welcomeSeen) StorageKeys.welcomeSeen: true,
  });
  final preferences = await SharedPreferences.getInstance();
  final dependencies = AppDependencies(
    preferences: preferences,
    sessionStore: _SignedOutSessionStore(),
  );
  final router = GoRouter(
    initialLocation: AuthRoutes.signinPath,
    routes: [
      GoRoute(
        path: AuthRoutes.signinPath,
        builder: (_, _) => const Scaffold(body: Text('Sign in page')),
      ),
      GoRoute(
        path: AuthRoutes.signUpPath,
        builder: (_, _) => const Scaffold(body: Text('Sign up page')),
      ),
    ],
  );
  addTearDown(() async {
    router.dispose();
    await dependencies.welcome.welcomeCubit.close();
  });
  return _Harness(dependencies, router);
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(minutes: 1));
}

void main() {
  setUpAll(() => dotenv.load(fileName: '.env', isOptional: true));

  testWidgets('a first-time driver sees the welcome over sign in', (
    tester,
  ) async {
    final harness = await _harness(tester);

    await tester.pumpWidget(
      App(dependencies: harness.dependencies, router: harness.router),
    );
    await tester.pumpAndSettle();

    expect(find.text(_welcomeTitle), findsOneWidget);

    await tester.tap(find.text('I have an account'));
    await tester.pumpAndSettle();

    expect(find.text(_welcomeTitle), findsNothing);
    expect(find.text('Sign in page'), findsOneWidget);
    expect(
      harness.dependencies.preferences.getBool(StorageKeys.welcomeSeen),
      isTrue,
    );
    await _unmount(tester);
  });

  testWidgets('become a driver opens sign up', (tester) async {
    final harness = await _harness(tester);

    await tester.pumpWidget(
      App(dependencies: harness.dependencies, router: harness.router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Become a driver'));
    await tester.pumpAndSettle();

    expect(find.text('Sign up page'), findsOneWidget);
    expect(find.text(_welcomeTitle), findsNothing);
    await _unmount(tester);
  });

  testWidgets('back closes the welcome and stays on sign in', (tester) async {
    final harness = await _harness(tester);

    await tester.pumpWidget(
      App(dependencies: harness.dependencies, router: harness.router),
    );
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text(_welcomeTitle), findsNothing);
    expect(find.text('Sign in page'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('returning drivers skip the welcome', (tester) async {
    final harness = await _harness(tester, welcomeSeen: true);

    await tester.pumpWidget(
      App(dependencies: harness.dependencies, router: harness.router),
    );
    await tester.pumpAndSettle();

    expect(find.text(_welcomeTitle), findsNothing);
    await _unmount(tester);
  });

  testWidgets('signed-in drivers skip the welcome on first launch', (
    tester,
  ) async {
    final harness = await _harness(tester);

    await tester.pumpWidget(
      App(
        dependencies: harness.dependencies,
        router: harness.router,
        signedIn: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(_welcomeTitle), findsNothing);
    await _unmount(tester);
  });

  testWidgets('launch splash plays, then hands off to the welcome', (
    tester,
  ) async {
    final harness = await _harness(tester);
    final mark = await tester.runAsync<LottieComposition?>(loadBrandMark);
    expect(mark, isNotNull);
    expect(mark!.getMarker('ride'), isNotNull);

    await tester.pumpWidget(
      App(
        dependencies: harness.dependencies,
        router: harness.router,
        launchMark: mark,
      ),
    );

    expect(find.byType(LaunchSplashOverlay), findsOneWidget);
    expect(find.text(_welcomeTitle), findsNothing);

    await tester.pumpAndSettle();

    expect(find.byType(LaunchSplashOverlay), findsNothing);
    expect(find.text(_welcomeTitle), findsOneWidget);
    await _unmount(tester);
  });
}
