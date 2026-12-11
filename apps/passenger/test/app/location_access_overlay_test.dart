import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/app/app.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/core/session/storage_keys.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _searchPath =
    '${AppRoutes.passengerModulePath}${BookingRoutes.searchDestinationPath}';

class _MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

class _MockLocationAccessRepository extends Mock
    implements LocationAccessRepository {}

void main() {
  testWidgets('shows location recovery after entering destination search', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      StorageKeys.welcomeSeen: true,
    });
    final preferences = await SharedPreferences.getInstance();
    final session = _MockSessionBloc();
    when(() => session.state).thenReturn(const GuestSession());
    final repository = _MockLocationAccessRepository();
    when(() => repository.accessStateChanges)
        .thenAnswer((_) => const Stream.empty());
    when(repository.startMonitoring)
        .thenAnswer((_) async => LocationAccessState.serviceDisabled);
    when(repository.dispose).thenAnswer((_) async {});
    final location = LocationAccessCubit(repository: repository);
    final realtime = RealtimeWebSocketClient(
      uri: Uri.parse('ws://localhost/realtime'),
      tokenProvider: () async => null,
    );
    final dependencies = AppDependencies(
      preferences: preferences,
      sessionBloc: session,
      locationAccessCubit: location,
      realtimeClient: realtime,
    );
    final router = GoRouter(
      initialLocation: AuthRoutes.signinPath,
      routes: [
        GoRoute(
          path: AuthRoutes.signinPath,
          builder: (_, _) => const Scaffold(body: Text('Sign in')),
        ),
        GoRoute(
          path: _searchPath,
          builder: (_, _) => const Scaffold(body: Text('Destination search')),
        ),
      ],
    );
    addTearDown(() async {
      router.dispose();
      await location.close();
      await realtime.dispose();
      await dependencies.bookingDraftCubit.close();
      await dependencies.lifecycleCoordinator.dispose();
      await dependencies.networkAvailability.dispose();
    });

    await tester.pumpWidget(App(dependencies: dependencies, router: router));
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(LocationAccessOverlay), findsNothing);
    expect(location.state, isA<LocationAccessUnavailable>());

    router.go(_searchPath);
    await tester.pumpAndSettle();

    expect(find.text('Destination search'), findsOneWidget);
    expect(find.text('Location services are off'), findsOneWidget);
    expect(find.text('Open location settings'), findsOneWidget);

    unawaited(router.push<void>(AuthRoutes.signinPath));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(LocationAccessOverlay), findsNothing);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Location services are off'), findsOneWidget);

    router.go(AuthRoutes.signinPath);
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(LocationAccessOverlay), findsNothing);
  });
}
