import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/pages/account_page.dart';
import 'package:passenger/src/features/settings/settings_routes.dart';

class MockProfileCubit extends MockCubit<ProfileState>
    implements ProfileCubit {}

class MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

void main() {
  late MockProfileCubit profileCubit;
  late MockSessionBloc sessionBloc;

  setUp(() {
    profileCubit = MockProfileCubit();
    sessionBloc = MockSessionBloc();
    when(() => profileCubit.state).thenReturn(
      const ProfileState(
        name: 'Test Passenger',
        phone: '+639170000001',
        email: 'passenger@example.com',
      ),
    );
    when(() => sessionBloc.state)
        .thenReturn(const AuthenticatedSession(passengerId: 'passenger-1'));
  });

  Widget buildSubject({VoidCallback? onLogout}) {
    return MaterialApp(
      theme: AppTheme.main,
      home: MultiBlocProvider(
        providers: [
          BlocProvider<ProfileCubit>.value(value: profileCubit),
          BlocProvider<SessionBloc>.value(value: sessionBloc),
        ],
        child: AccountPage(onLogout: onLogout),
      ),
    );
  }

  testWidgets(
    'shows a profile skeleton only until account details are available',
    (tester) async {
      final cachedProfile = profileCubit.state;
      final states = StreamController<ProfileState>();
      addTearDown(states.close);
      whenListen(
        profileCubit,
        states.stream,
        initialState: const ProfileState(isLoading: true),
      );

      await tester.pumpWidget(buildSubject());
      expect(
        find.byKey(const ValueKey<String>('passenger-account-profile-loading')),
        findsOneWidget,
      );
      expect(find.byType(LinearProgressIndicator), findsNothing);

      states.add(cachedProfile.copyWith(isLoading: true));
      await tester.pump();
      expect(find.text('Test Passenger'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('passenger-account-profile-loading')),
        findsNothing,
      );
    },
  );

  testWidgets('opens personal details from the profile card', (tester) async {
    await tester.pumpWidget(buildSubject());

    expect(find.text('Test Passenger'), findsOneWidget);
    expect(find.text('+63 917 000 0001'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('passenger-account-profile')),
      findsOneWidget,
    );
    expect(find.text('Personal Details'), findsNothing);
    expect(find.text('Safety Center'), findsNothing);
    expect(find.text('Settings'), findsNothing);
    expect(
      find.bySemanticsLabel(
        'Test Passenger, +63 917 000 0001, Personal details',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('scales the profile card while pressed', (tester) async {
    await tester.pumpWidget(buildSubject());
    final card = find.byKey(
      const ValueKey<String>('passenger-account-profile'),
    );
    final transition = tester.widget<ScaleTransition>(
      find.ancestor(of: card, matching: find.byType(ScaleTransition)).first,
    );

    final gesture = await tester.startGesture(tester.getCenter(card));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(transition.scale.value, lessThan(1.0));

    await gesture.cancel();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(transition.scale.value, closeTo(1.0, 1e-6));
  });

  testWidgets('falls back to email when no phone is on file', (tester) async {
    when(() => profileCubit.state).thenReturn(
      const ProfileState(
        name: 'Test Passenger',
        email: 'passenger@example.com',
      ),
    );

    await tester.pumpWidget(buildSubject());

    expect(find.text('passenger@example.com'), findsOneWidget);
  });

  testWidgets('shows the session name instead of an email fallback name', (
    tester,
  ) async {
    when(() => profileCubit.state).thenReturn(
      const ProfileState(
        name: 'passenger@example.com',
        email: 'passenger@example.com',
      ),
    );
    when(() => sessionBloc.state).thenReturn(
      const AuthenticatedSession(
        passengerId: 'passenger-1',
        passengerName: 'Jane Doe',
      ),
    );

    await tester.pumpWidget(buildSubject());

    expect(find.text('Jane Doe'), findsOneWidget);
    expect(find.text('JD'), findsOneWidget);
  });

  testWidgets('does not render cached identity after the session ends', (
    tester,
  ) async {
    when(() => sessionBloc.state).thenReturn(const GuestSession());

    await tester.pumpWidget(buildSubject(onLogout: () {}));

    expect(find.text('Test Passenger'), findsNothing);
    expect(find.text('Passenger'), findsOneWidget);
    expect(find.text('Add your mobile number'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('passenger-account-profile')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('passenger-account-logout')),
      findsNothing,
    );
  });

  testWidgets('uses the fixed default surface and foreground contract', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    final title = tester.widget<Text>(find.text('Account'));

    expect(scaffold.backgroundColor, isNull);
    expect(
      Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor,
      AppTheme.main.scaffoldBackgroundColor,
    );
    expect(title.style?.color, AppTheme.main.colorScheme.onSurface);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps account destinations without a separate settings page', (
    tester,
  ) async {
    var logoutCount = 0;
    await tester.pumpWidget(buildSubject(onLogout: () => logoutCount++));

    expect(find.text('Saved places'), findsOneWidget);
    expect(find.text('Profile and saved places'), findsNothing);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    expect(find.text('Preferences'), findsNothing);
    expect(find.text('About EasyRide'), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('passenger-account-logout')),
      300,
    );
    await tester.tap(find.byKey(const ValueKey('passenger-account-logout')));
    await tester.pumpAndSettle();
    expect(find.text('Log out?'), findsOneWidget);
    expect(logoutCount, 0);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Log out?'), findsNothing);
    expect(logoutCount, 0);

    await tester.tap(find.byKey(const ValueKey('passenger-account-logout')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AppConfirmDialog),
        matching: find.text('Log out'),
      ),
    );
    await tester.pumpAndSettle();
    expect(logoutCount, 1);
  });

  testWidgets('keeps the bottom scroll clearance tight above the tab bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildSubject(onLogout: () {}));

    final scrollView = find.byKey(
      const ValueKey<String>('passenger-account-scroll'),
    );
    await tester.drag(scrollView, const Offset(0, -1200));
    await tester.pump();

    final scrollRect = tester.getRect(scrollView);
    final logoutRect = tester.getRect(
      find.byKey(const ValueKey('passenger-account-logout')),
    );
    expect(scrollRect.bottom - logoutRect.bottom, lessThanOrEqualTo(90));
    expect(tester.takeException(), isNull);
  });

  testWidgets('disables OS touch splash and fits narrow large text viewports', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.8)),
          child: child!,
        ),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ProfileCubit>.value(value: profileCubit),
            BlocProvider<SessionBloc>.value(value: sessionBloc),
          ],
          child: AccountPage(onLogout: () {}),
        ),
      ),
    );

    final detailsTile = tester.widget<InkWell>(
      find.byKey(const ValueKey<String>('passenger-account-profile')),
    );
    expect(detailsTile.enableFeedback, isFalse);
    expect(detailsTile.splashFactory, NoSplash.splashFactory);
    expect(
      detailsTile.overlayColor?.resolve({WidgetState.pressed}),
      Colors.transparent,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reaches security, help and legal pages', (tester) async {
    final opened = <String>[];
    final routes = [
      (
        title: 'Change password',
        location: const ChangePasswordRoute().location,
      ),
      (title: 'Delete account', location: const DeleteAccountRoute().location),
      (
        title: 'Help and support',
        location: const HelpAndSupportRoute().location,
      ),
      (
        title: 'Terms of Service',
        location: const TermsOfServiceRoute().location,
      ),
      (title: 'Privacy Policy', location: const PrivacyPolicyRoute().location),
    ];
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider<ProfileCubit>.value(value: profileCubit),
              BlocProvider<SessionBloc>.value(value: sessionBloc),
            ],
            child: const AccountPage(),
          ),
        ),
        for (final entry in routes)
          GoRoute(
            path: entry.location,
            builder: (context, state) {
              opened.add(entry.location);
              return Text('page ${entry.location}');
            },
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.main, routerConfig: router),
    );

    for (final entry in routes) {
      await tester.scrollUntilVisible(find.text(entry.title), 200);
      await tester.tap(find.text(entry.title));
      await tester.pumpAndSettle();
      expect(find.text('page ${entry.location}'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
    }
    expect(opened, [for (final entry in routes) entry.location]);
  });

  testWidgets('hides security actions from guests', (tester) async {
    when(() => sessionBloc.state).thenReturn(const GuestSession());

    await tester.pumpWidget(buildSubject());

    expect(find.text('Change password'), findsNothing);
    expect(find.text('Delete account'), findsNothing);
    await tester.scrollUntilVisible(find.text('Privacy Policy'), 200);
    expect(find.text('Terms of Service'), findsOneWidget);
  });
}
