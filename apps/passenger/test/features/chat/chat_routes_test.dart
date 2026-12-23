import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/chat/chat_routes.dart';
import 'package:passenger/src/features/home/home_routes.dart';

void main() {
  testWidgets(
    'unavailable chat back button navigates to home when opened directly',
    (tester) async {
      final router = GoRouter(
        initialLocation: const DriverChatRoute().location,
        routes: [
          ...chatRoutes,
          GoRoute(
            path: HomeRoutes.fullHomePath,
            name: HomeRoutes.home,
            builder: (_, _) => const Scaffold(body: Text('Passenger Home')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'This conversation is unavailable. Return to the trip and try again.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byIcon(AppIcons.arrowLeft));
      await tester.pumpAndSettle();

      expect(find.text('Passenger Home'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        HomeRoutes.fullHomePath,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unavailable chat back button pops when a previous route exists',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/previous',
        routes: [
          GoRoute(
            path: '/previous',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    unawaited(const DriverChatRoute().push<void>(context)),
                child: const Text('Open Chat'),
              ),
            ),
          ),
          ...chatRoutes,
          GoRoute(
            path: HomeRoutes.fullHomePath,
            name: HomeRoutes.home,
            builder: (_, _) => const Scaffold(body: Text('Passenger Home')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Chat'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(AppIcons.arrowLeft));
      await tester.pumpAndSettle();

      expect(find.text('Open Chat'), findsOneWidget);
      expect(find.text('Passenger Home'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('knows which chat is open on top of another page', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/trip',
      routes: [
        for (final path in ['/trip', '/help', ChatRoutes.fullDriverChatPath])
          GoRoute(path: path, builder: (_, _) => Text(path)),
      ],
    );
    addTearDown(router.dispose);
    expect(router.isChatOpen('room-1'), isFalse);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(router.isChatOpen('room-1'), isFalse);

    unawaited(
      router.push<void>(
        ChatRoutes.fullDriverChatPath,
        extra: const DriverChatRouteExtra(roomId: 'room-1', userId: '3'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.isChatOpen('room-1'), isTrue);
    expect(router.isChatOpen('room-2'), isFalse);

    unawaited(router.push<void>('/help'));
    await tester.pumpAndSettle();
    expect(router.isChatOpen('room-1'), isFalse);

    router.pop();
    await tester.pumpAndSettle();
    expect(router.isChatOpen('room-1'), isTrue);

    router.pop();
    await tester.pumpAndSettle();
    expect(router.isChatOpen('room-1'), isFalse);
  });
}
