import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/app/app.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/launch/launch_splash_overlay.dart';
import 'package:passenger/src/core/brand/brand_mark.dart';
import 'package:passenger/src/core/session/storage_keys.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _homePath = HomeRoutes.fullHomePath;

class _MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

class _MockLocationAccessRepository extends Mock
    implements LocationAccessRepository {}

final class _Harness {
  _Harness(this.dependencies, this.router, this.location, this.repository);

  final AppDependencies dependencies;
  final GoRouter router;
  final LocationAccessCubit location;
  final _MockLocationAccessRepository repository;
}

Future<_Harness> _harness(
  WidgetTester tester, {
  required SessionState session,
  bool welcomeSeen = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    if (welcomeSeen) StorageKeys.welcomeSeen: true,
  });
  final preferences = await SharedPreferences.getInstance();
  final sessionBloc = _MockSessionBloc();
  when(() => sessionBloc.state).thenReturn(session);
  final repository = _MockLocationAccessRepository();
  when(() => repository.accessStateChanges)
      .thenAnswer((_) => const Stream.empty());
  when(repository.startMonitoring)
      .thenAnswer((_) async => LocationAccessState.ready);
  when(repository.dispose).thenAnswer((_) async {});
  final location = LocationAccessCubit(repository: repository);
  final realtime = RealtimeWebSocketClient(
    uri: Uri.parse('ws://localhost/realtime'),
    tokenProvider: () async => null,
  );
  final dependencies = AppDependencies(
    preferences: preferences,
    sessionBloc: sessionBloc,
    locationAccessCubit: location,
    realtimeClient: realtime,
  );
  final router = GoRouter(
    initialLocation: _homePath,
    routes: [
      GoRoute(
        path: _homePath,
        builder: (_, _) => const Scaffold(body: Text('Home')),
      ),
      GoRoute(
        path: AuthRoutes.signinPath,
        builder: (_, _) => const Scaffold(body: Text('Sign in page')),
      ),
    ],
  );
  addTearDown(() async {
    router.dispose();
    await location.close();
    await realtime.dispose();
    await dependencies.welcome.welcomeCubit.close();
    await dependencies.bookingDraftCubit.close();
    await dependencies.lifecycleCoordinator.dispose();
    await dependencies.networkAvailability.dispose();
  });
  return _Harness(dependencies, router, location, repository);
}

void main() {
  testWidgets('first-time guest sees the welcome before location starts', (
    tester,
  ) async {
    final harness = await _harness(tester, session: const GuestSession());

    await tester.pumpWidget(
      App(dependencies: harness.dependencies, router: harness.router),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to EasyRide'), findsOneWidget);
    verifyNever(harness.repository.startMonitoring);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to EasyRide'), findsNothing);
    verify(harness.repository.startMonitoring).called(1);
    expect(
      harness.dependencies.preferences.getBool(StorageKeys.welcomeSeen),
      isTrue,
    );
  });

  testWidgets('welcome sign in opens the sign in page', (tester) async {
    final harness = await _harness(tester, session: const GuestSession());

    await tester.pumpWidget(
      App(dependencies: harness.dependencies, router: harness.router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have an account'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in page'), findsOneWidget);
    expect(find.text('Welcome to EasyRide'), findsNothing);
  });

  testWidgets('back button closes the welcome', (tester) async {
    final harness = await _harness(tester, session: const GuestSession());

    await tester.pumpWidget(
      App(dependencies: harness.dependencies, router: harness.router),
    );
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Welcome to EasyRide'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('returning guests skip the welcome', (tester) async {
    final seen = await _harness(
      tester,
      session: const GuestSession(),
      welcomeSeen: true,
    );
    await tester.pumpWidget(
      App(dependencies: seen.dependencies, router: seen.router),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welcome to EasyRide'), findsNothing);
    verify(seen.repository.startMonitoring).called(1);
  });

  testWidgets('signed-in passengers skip the welcome on first launch', (
    tester,
  ) async {
    final harness = await _harness(
      tester,
      session: const AuthenticatedSession(passengerId: 'p-1'),
    );
    await tester.pumpWidget(
      App(dependencies: harness.dependencies, router: harness.router),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to EasyRide'), findsNothing);
    verify(harness.repository.startMonitoring).called(1);
  });

  testWidgets('launch splash plays, then hands off to the welcome', (
    tester,
  ) async {
    final harness = await _harness(tester, session: const GuestSession());
    final mark = await tester.runAsync<LottieComposition?>(loadBrandMark);
    expect(mark, isNotNull);

    await tester.pumpWidget(
      App(
        dependencies: harness.dependencies,
        router: harness.router,
        launchMark: mark,
      ),
    );

    expect(find.byType(LaunchSplashOverlay), findsOneWidget);
    expect(find.text('Welcome to EasyRide'), findsNothing);

    await tester.pumpAndSettle();

    expect(find.byType(LaunchSplashOverlay), findsNothing);
    expect(find.text('Welcome to EasyRide'), findsOneWidget);
  });
}
