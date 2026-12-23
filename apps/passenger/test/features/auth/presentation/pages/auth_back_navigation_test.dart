import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:passenger/src/features/auth/presentation/bloc/sign_in/sign_in_bloc.dart';
import 'package:passenger/src/features/auth/presentation/bloc/sign_up/sign_up_bloc.dart';
import 'package:passenger/src/features/auth/presentation/pages/sign_in_page.dart';
import 'package:passenger/src/features/auth/presentation/pages/sign_up_page.dart';
import 'package:passenger/src/features/home/home_routes.dart';

class _AuthRepository extends Mock implements AuthRepository {}

void main() {
  late GoRouter router;

  Future<void> openGuestHome(WidgetTester tester) async {
    final repository = _AuthRepository();
    router = GoRouter(
      initialLocation: const HomeRoute().location,
      routes: [
        ShellRoute(
          builder: (_, _, child) => child,
          routes: [
            GoRoute(
              path: const HomeRoute().location,
              builder: (_, _) => const Scaffold(body: Text('Guest home')),
            ),
          ],
        ),
        GoRoute(
          path: const SignInRoute().location,
          builder: (_, _) => SignInPage(signInBloc: SignInBloc(repository)),
        ),
        GoRoute(
          path: const SignUpRoute().location,
          builder: (_, _) => SignUpPage(signUpBloc: SignUpBloc(repository)),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.main, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String location) async {
    router.push<void>(location).ignore();
    await tester.pumpAndSettle();
  }

  Future<void> tapLink(WidgetTester tester, String label) async {
    final link = find.widgetWithText(TextButton, label);
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
  }

  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('back from sign up returns to sign in, then home', (
    tester,
  ) async {
    await openGuestHome(tester);
    await open(tester, const SignInRoute().location);
    await tapLink(tester, 'Sign up');
    expect(find.byType(SignUpPage), findsOneWidget);

    await systemBack(tester);
    expect(find.byType(SignInPage), findsOneWidget);
    expect(find.byType(SignUpPage), findsNothing);

    await systemBack(tester);
    expect(find.text('Guest home'), findsOneWidget);
  });

  testWidgets('the back button on sign up returns to sign in', (tester) async {
    await openGuestHome(tester);
    await open(tester, const SignInRoute().location);
    await tapLink(tester, 'Sign up');

    tester.widget<AppAuthLayout>(find.byType(AppAuthLayout)).onBack!();
    await tester.pumpAndSettle();

    expect(find.byType(SignInPage), findsOneWidget);
  });

  testWidgets('switching between the pages does not stack copies', (
    tester,
  ) async {
    await openGuestHome(tester);
    await open(tester, const SignInRoute().location);
    for (var i = 0; i < 3; i++) {
      await tapLink(tester, 'Sign up');
      await tapLink(tester, 'Sign in');
    }
    expect(find.byType(SignInPage), findsOneWidget);

    await systemBack(tester);
    expect(find.text('Guest home'), findsOneWidget);
  });

  testWidgets('sign in opened from a direct sign up goes back home', (
    tester,
  ) async {
    await openGuestHome(tester);
    await open(tester, const SignUpRoute().location);
    await tapLink(tester, 'Sign in');
    expect(find.byType(SignInPage), findsOneWidget);

    await systemBack(tester);
    expect(find.text('Guest home'), findsOneWidget);
  });
}
