import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('root redirect only handles the exact app root', () {
    expect(
      authRootRedirect(Uri.parse(AuthRoutes.rootPath)),
      HomeRoutes.fullHomePath,
    );
    expect(authRootRedirect(Uri.parse(AuthRoutes.signinPath)), isNull);
    expect(authRootRedirect(Uri.parse(AuthRoutes.signupPath)), isNull);
  });

  testWidgets('auth form routes enter from the right like driver transition', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    final dependencies = AppDependencies(preferences: preferences, dio: Dio());
    addTearDown(() async {
      await dependencies.bookingDraftCubit.close();
      await dependencies.lifecycleCoordinator.dispose();
      await dependencies.networkAvailability.dispose();
    });

    late AppTransitionPage<void> signInPage;
    late AppTransitionPage<void> signUpPage;
    late AppTransitionPage<void> forgotPasswordPage;

    final router = GoRouter(
      initialLocation: AuthRoutes.signinPath,
      routes: [
        GoRoute(
          path: AuthRoutes.signinPath,
          name: AuthRoutes.signin,
          pageBuilder: (context, state) {
            signInPage = const SignInRoute().buildPage(
              context,
              state,
            ) as AppTransitionPage<void>;
            return AppTransitionPage<void>.push(
              key: state.pageKey,
              child: const KeyedSubtree(
                key: ValueKey<String>('sign-in-page'),
                child: Text('Sign in'),
              ),
            );
          },
        ),
        GoRoute(
          path: AuthRoutes.signupPath,
          name: AuthRoutes.signup,
          pageBuilder: (context, state) {
            signUpPage = const SignUpRoute().buildPage(
              context,
              state,
            ) as AppTransitionPage<void>;
            return AppTransitionPage<void>.push(
              key: state.pageKey,
              child: const KeyedSubtree(
                key: ValueKey<String>('sign-up-page'),
                child: Text('Sign up'),
              ),
            );
          },
        ),
        GoRoute(
          path: AuthRoutes.forgotPasswordPath,
          name: AuthRoutes.forgotPassword,
          pageBuilder: (context, state) {
            forgotPasswordPage = const ForgotPasswordRoute().buildPage(
              context,
              state,
            ) as AppTransitionPage<void>;
            return AppTransitionPage<void>.push(
              key: state.pageKey,
              child: const Text('Forgot password'),
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      AppDependenciesScope(
        dependencies: dependencies,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(signInPage.transitionKind, AppPageTransitionKind.push);
    expect(signInPage.fromRight, isTrue);
    expect(signInPage.transitionDuration, AppTransitions.pushDuration);

    unawaited(router.push(AuthRoutes.signupPath));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('Sign up'), findsOneWidget);
    _expectEntryOffset(
      tester,
      const ValueKey<String>('sign-up-page'),
      horizontal: 1,
    );
    expect(signUpPage.transitionKind, AppPageTransitionKind.push);
    expect(signUpPage.fromRight, isTrue);
    await tester.pumpAndSettle();

    unawaited(router.push(AuthRoutes.forgotPasswordPath));
    await tester.pumpAndSettle();
    expect(forgotPasswordPage.transitionKind, AppPageTransitionKind.push);
    expect(forgotPasswordPage.fromRight, isTrue);

    unawaited(router.push(AuthRoutes.signinPath));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('Sign in'), findsOneWidget);
    _expectEntryOffset(
      tester,
      const ValueKey<String>('sign-in-page'),
      horizontal: 1,
    );
  });
}

void _expectEntryOffset(
  WidgetTester tester,
  ValueKey<String> pageKey, {
  required double horizontal,
}) {
  final slides = tester
      .widgetList<SlideTransition>(
        find.ancestor(
          of: find.byKey(pageKey),
          matching: find.byType(SlideTransition),
        ),
      )
      .toList();
  final offset = slides.first.position.value;
  expect(offset.dx, closeTo(horizontal, 0.01));
  expect(offset.dy, closeTo(0, 0.01));
}
