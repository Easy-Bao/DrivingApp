import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/guest_action_bar.dart';
import 'package:passenger/src/app/navigation/guest_help_bottom_sheet.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/settings/settings_routes.dart';

void main() {
  testWidgets('guest auth and help actions open the expected routes', (
    tester,
  ) async {
    Future<void> openHelp(BuildContext context) async {
      final action = await showGuestHelpBottomSheet(context);
      if (!context.mounted || action == null) return;
      switch (action) {
        case GuestHelpAction.resetPassword:
          unawaited(const ForgotPasswordRoute().push<void>(context));
        case GuestHelpAction.termsOfService:
          unawaited(const TermsOfServiceRoute().push<void>(context));
      }
    }

    final router = GoRouter(
      initialLocation: const HomeRoute().location,
      routes: [
        GoRoute(
          path: const HomeRoute().location,
          builder: (context, state) => Scaffold(
            bottomNavigationBar: GuestActionBar(
              onSignUp: () =>
                  unawaited(const SignUpRoute().push<void>(context)),
              onSignIn: () =>
                  unawaited(const SignInRoute().push<void>(context)),
              onHelp: () => unawaited(openHelp(context)),
            ),
          ),
        ),
        GoRoute(
          path: const SignUpRoute().location,
          builder: (_, _) => const Text('Sign up screen'),
        ),
        GoRoute(
          path: const SignInRoute().location,
          builder: (_, _) => const Text('Sign in screen'),
        ),
        GoRoute(
          path: const ForgotPasswordRoute().location,
          builder: (_, _) => const Text('Forgot password screen'),
        ),
        GoRoute(
          path: const TermsOfServiceRoute().location,
          builder: (_, _) => const Text('Terms screen'),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.main, routerConfig: router),
    );
    await tester.pump();

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Sign up screen'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in screen'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Need help?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset password'));
    await tester.pumpAndSettle();
    expect(find.text('Forgot password screen'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Need help?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terms of Service'));
    await tester.pumpAndSettle();
    expect(find.text('Terms screen'), findsOneWidget);

    router.dispose();
  });
}
