import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/app/app.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking_draft/booking_draft_cubit.dart';
import 'package:passenger/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';

const _searchPath =
    '${AppRoutes.passengerModulePath}${BookingRoutes.searchDestinationPath}';

class _MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

class _MockLocationAccessRepository extends Mock
    implements LocationAccessRepository {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _TestModule extends Module {
  _TestModule(this.session, this.location);

  final SessionBloc session;
  final LocationAccessCubit location;

  @override
  void binds(Injector injector) {
    injector
      ..addSingleton<SessionBloc>((_) => session)
      ..addSingleton<LocationAccessCubit>((_) => location)
      ..addLazySingleton<AppLifecycleCoordinator>(
        (_) => AppLifecycleCoordinator(),
      )
      ..addLazySingleton<BookingDraftCubit>((_) => BookingDraftCubit())
      ..addLazySingleton<ProfileCubit>(
        (_) => ProfileCubit(repository: _MockProfileRepository()),
      );
  }

  @override
  List<ModularRoute> get routes => [
    ChildRoute(
      AuthRoutes.signinPath,
      child: (_, _) => const Scaffold(body: Text('Sign in')),
    ),
    ChildRoute(
      _searchPath,
      child: (_, _) => const Scaffold(body: Text('Destination search')),
    ),
  ];
}

void main() {
  testWidgets('shows location recovery after entering destination search', (
    tester,
  ) async {
    final session = _MockSessionBloc();
    when(() => session.state).thenReturn(const GuestSession());
    final repository = _MockLocationAccessRepository();
    when(() => repository.accessStateChanges)
        .thenAnswer((_) => const Stream.empty());
    when(repository.startMonitoring)
        .thenAnswer((_) async => LocationAccessState.serviceDisabled);
    when(repository.dispose).thenAnswer((_) async {});
    final location = LocationAccessCubit(repository: repository);
    addTearDown(location.close);

    await Modular.configure(
      appModule: _TestModule(session, location),
      initialRoute: AuthRoutes.signinPath,
      debugLogDiagnostics: false,
      debugLogDiagnosticsGoRouter: false,
      debugLogEventBus: false,
    );
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(LocationAccessOverlay), findsNothing);
    expect(location.state, isA<LocationAccessUnavailable>());

    Modular.routerConfig.go(_searchPath);
    await tester.pumpAndSettle();

    expect(find.text('Destination search'), findsOneWidget);
    expect(find.text('Location services are off'), findsOneWidget);
    expect(find.text('Open Location Settings'), findsOneWidget);

    unawaited(Modular.routerConfig.push<void>(AuthRoutes.signinPath));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(LocationAccessOverlay), findsNothing);

    Modular.routerConfig.pop();
    await tester.pumpAndSettle();
    expect(find.text('Location services are off'), findsOneWidget);

    Modular.routerConfig.go(AuthRoutes.signinPath);
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(LocationAccessOverlay), findsNothing);
  });
}
