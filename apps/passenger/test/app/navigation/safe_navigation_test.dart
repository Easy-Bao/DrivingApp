import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/safe_navigation.dart';
import 'package:passenger/src/features/home/home_routes.dart';

void main() {
  GoRouter router(String initialLocation) => GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: const HomeRoute().location,
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/page'),
            child: const Text('Home page'),
          ),
        ),
      ),
      GoRoute(
        path: '/page',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.popOrGoRoute(const HomeRoute()),
            child: const Text('Back'),
          ),
        ),
      ),
    ],
  );

  testWidgets('a page opened from a link goes to the typed fallback route', (
    tester,
  ) async {
    final config = router('/page');
    addTearDown(config.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: config));

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Home page'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a pushed page goes back', (tester) async {
    final config = router(const HomeRoute().location);
    addTearDown(config.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: config));
    await tester.tap(find.text('Home page'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Home page'), findsOneWidget);
    expect(config.canPop(), isFalse);
  });
}
