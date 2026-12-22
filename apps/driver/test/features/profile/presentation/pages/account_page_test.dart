import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_state.dart';
import 'package:driver/src/features/profile/presentation/pages/account_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:skeletonizer/skeletonizer.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

Future<void> _noopLogout() async {}

void main() {
  late _MockProfileRepository repository;

  setUp(() {
    repository = _MockProfileRepository();
    when(() => repository.getCachedAccount()).thenAnswer(
      (_) async => const AccountSnapshot(
        name: 'Bao Driver',
        phone: '+639170000001',
        email: 'bao@example.com',
        vehicleType: 'Motorcycle',
        plateNumber: 'XYZ-123',
        ratingLabel: '4.8',
      ),
    );
    when(() => repository.refreshAccount()).thenAnswer(
      (_) async => const Err(
        NetworkFailure('Account refresh is unavailable in this widget test.'),
      ),
    );
  });

  testWidgets('matches the passenger account layout with driver details', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider(
          create: (_) {
            final cubit = AccountCubit(repository: repository);
            unawaited(cubit.load());
            return cubit;
          },
          child: const AccountPage(onLogout: _noopLogout),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bao Driver'), findsOneWidget);
    expect(find.text('+639170000001'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Personal details'), findsNothing);
    expect(find.text('Driving'), findsOneWidget);
    expect(find.textContaining('Motorcycle'), findsOneWidget);
    expect(find.textContaining('XYZ-123'), findsOneWidget);
    expect(find.text('Ratings and trip reliability'), findsNothing);
    expect(find.text('Performance'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('License, registration, insurance, ID'), findsNothing);
    expect(find.text('Updates', skipOffstage: false), findsNothing);
    expect(find.text('APP SETTINGS'), findsNothing);
    expect(find.text('Device', skipOffstage: false), findsNothing);
    expect(find.text('Battery use', skipOffstage: false), findsNothing);
    expect(find.text('Settings'), findsNothing);
    expect(find.text('Location, support, and app details'), findsNothing);
    expect(find.text('About EasyRide'), findsNothing);
    expect(
      find.text('Alerts and security', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('Change password', skipOffstage: false), findsOneWidget);
    expect(find.text('Delete account', skipOffstage: false), findsNothing);
    expect(find.text('Help and legal', skipOffstage: false), findsOneWidget);
    expect(find.text('Help and support', skipOffstage: false), findsOneWidget);
    expect(find.text('Terms of Service', skipOffstage: false), findsOneWidget);
    expect(find.text('Privacy Policy', skipOffstage: false), findsOneWidget);
    expect(find.text('Account Settings'), findsNothing);
    expect(
      tester.getSize(find.byKey(const ValueKey('driver-profile-avatar'))),
      const Size(56, 56),
    );
    expect(find.byTooltip('Refresh account'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'disables platform touch splashes and stays readable at 2x scale',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: BlocProvider(
            create: (_) {
              final cubit = AccountCubit(repository: repository);
              unawaited(cubit.load());
              return cubit;
            },
            child: const AccountPage(onLogout: _noopLogout),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final summaryInkWell = tester.widget<InkWell>(
        find.byKey(const ValueKey<String>('driver-profile-summary')),
      );
      expect(summaryInkWell.enableFeedback, isFalse);
      expect(summaryInkWell.splashFactory, NoSplash.splashFactory);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('driver-account-logout')),
        200,
      );
      final logoutButton = tester.widget<OutlinedButton>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('driver-account-logout')),
          matching: find.byType(OutlinedButton),
        ),
      );
      expect(logoutButton.style?.enableFeedback, isFalse);
      expect(logoutButton.style?.splashFactory, NoSplash.splashFactory);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('uses the fixed default account surface contract', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider(
          create: (_) {
            final cubit = AccountCubit(repository: repository);
            unawaited(cubit.load());
            return cubit;
          },
          child: const AccountPage(onLogout: _noopLogout),
        ),
      ),
    );
    await tester.pumpAndSettle();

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

  testWidgets(
    'replaces line loading with profile skeleton on cold load and stays quiet while refreshing cached data',
    (tester) async {
      final cubit = AccountCubit(repository: repository)
        ..emit(const AccountState(isLoading: true));
      addTearDown(cubit.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: BlocProvider.value(
            value: cubit,
            child: const AccountPage(onLogout: _noopLogout),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(RefreshIndicator), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('driver-account-profile-loading')),
        findsOneWidget,
      );

      cubit.emit(
        const AccountState(
          isLoading: true,
          account: AccountSnapshot(name: 'Bao Driver', phone: '+639170000001'),
        ),
      );
      await tester.pump();

      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(Skeletonizer), findsNothing);
      expect(find.text('Bao Driver'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
