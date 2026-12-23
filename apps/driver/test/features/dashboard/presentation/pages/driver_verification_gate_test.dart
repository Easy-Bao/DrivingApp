import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:design_system/design_system.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/ride_flow/ride_flow_cubit.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/ride_flow/ride_flow_state.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:driver/src/features/dashboard/presentation/bloc/dashboard/dashboard_state.dart';
import 'package:driver/src/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:driver/src/features/profile/presentation/bloc/verification/driver_verification_cubit.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart' hide Route;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _Dashboard extends MockCubit<DashboardState> implements DashboardCubit {}

class _RideFlow extends MockCubit<RideFlowState> implements RideFlowCubit {}

class _Location extends MockCubit<LocationAccessViewState>
    implements LocationAccessCubit {}

class _Verification extends MockCubit<DriverVerification>
    implements DriverVerificationCubit {}

void main() {
  Future<void> showDashboard(
    WidgetTester tester,
    DriverVerification initial,
    Stream<DriverVerification> verificationStates,
  ) async {
    final dashboard = _Dashboard();
    final flow = _RideFlow();
    final location = _Location();
    final verification = _Verification();
    final lifecycle = AppLifecycleCoordinator();
    final realtime = RealtimeWebSocketClient(
      uri: Uri.parse('ws://example.test'),
      tokenProvider: () async => null,
    );
    whenListen(
      dashboard,
      const Stream<DashboardState>.empty(),
      initialState: const DashboardState(),
    );
    whenListen(verification, verificationStates, initialState: initial);
    when(verification.load).thenAnswer((_) async {});
    when(() => flow.state).thenReturn(const RideFlowInitial());
    when(() => location.state).thenReturn(const LocationAccessReady());
    when(
      () => dashboard.loadDispatchSnapshot(
        includeOffers: any(named: 'includeOffers'),
        silent: any(named: 'silent'),
      ),
    ).thenAnswer((_) async => true);
    when(() => dashboard.removeExpiredRideOffers()).thenReturn(false);

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => DashboardPage(
            lifecycleCoordinator: lifecycle,
            realtimeClient: realtime,
          ),
        ),
        GoRoute(
          path: ProfileRoutes.fullVerificationPath,
          builder: (_, _) => const Scaffold(body: Text('Verify your account')),
        ),
        GoRoute(
          path: ProfileRoutes.fullDocumentsPath,
          builder: (_, state) =>
              Scaffold(body: Text('Open ${state.uri.queryParameters['open']}')),
        ),
      ],
    );
    addTearDown(() async {
      router.dispose();
      await lifecycle.dispose();
      await realtime.dispose();
    });

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<DashboardCubit>.value(value: dashboard),
          BlocProvider<DriverVerificationCubit>.value(value: verification),
          BlocProvider<RideFlowCubit>.value(value: flow),
          BlocProvider<LocationAccessCubit>.value(value: location),
        ],
        child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      ),
    );
    await tester.pump();
  }

  testWidgets(
    'sends a driver with missing documents to verification at sign in',
    (tester) async {
      final states = StreamController<DriverVerification>();
      addTearDown(states.close);
      await showDashboard(tester, DriverVerification.unknown, states.stream);

      states.add(DriverVerification.needsDocuments);
      await tester.pumpAndSettle();

      expect(find.text('Verify your account'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('asks a verified driver without a face photo to add one', (
    tester,
  ) async {
    final states = StreamController<DriverVerification>();
    addTearDown(states.close);
    await showDashboard(tester, DriverVerification.unknown, states.stream);

    states.add(DriverVerification.needsFacePhoto);
    await tester.pumpAndSettle();
    expect(find.text('Open face-photo'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    expect(find.text('Add your profile photo to go online.'), findsOneWidget);
    expect(find.text('Add photo'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('asks a verified driver to update documents that ran out', (
    tester,
  ) async {
    final states = StreamController<DriverVerification>();
    addTearDown(states.close);
    await showDashboard(tester, DriverVerification.needsRenewal, states.stream);
    await tester.pumpAndSettle();

    expect(find.text('Update your documents to go online.'), findsOneWidget);
    expect(find.text('Update documents'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'keeps a signed in driver on the Dashboard when papers are needed later',
    (tester) async {
      final states = StreamController<DriverVerification>();
      addTearDown(states.close);
      await showDashboard(tester, DriverVerification.verified, states.stream);

      states.add(DriverVerification.needsDocuments);
      await tester.pumpAndSettle();

      expect(find.text('Verify your account'), findsNothing);
      expect(
        find.text('Upload your missing documents to go online.'),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('driver-availability-offline-action'),
        ),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );
}
