import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('preserves the route and opens state-specific settings', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var locationSettingsOpened = false;
    var retried = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Stack(
          children: [
            const ColoredBox(
              key: ValueKey<String>('underlying-route'),
              color: Colors.white,
              child: Center(child: Text('Current route')),
            ),
            LocationAccessOverlay(
              state: LocationAccessOverlayState.serviceDisabled,
              appName: 'EasyRide',
              onOpenLocationSettings: () => locationSettingsOpened = true,
              onTryAgain: () => retried = true,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Current route'), findsOneWidget);
    expect(find.text('Open Location Settings'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    final sheetSize = tester.getSize(
      find.byKey(const ValueKey<String>('location-access-overlay-sheet')),
    );
    expect(sheetSize.width, 320);
    expect(sheetSize.height, lessThan(350));

    await tester.tap(find.text('Open Location Settings'));
    await tester.tap(find.text('Try again'));

    expect(locationSettingsOpened, isTrue);
    expect(retried, isTrue);
  });

  testWidgets('uses retry as the only action for requestable permission', (
    tester,
  ) async {
    var retried = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: LocationAccessOverlay(
          state: LocationAccessOverlayState.permissionDenied,
          appName: 'EasyRide',
          onTryAgain: () => retried = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Open Location Settings'), findsNothing);
    expect(find.text('Open App Settings'), findsNothing);
    await tester.tap(find.text('Try again'));
    expect(retried, isTrue);
  });

  testWidgets('shows app settings for permanently denied permission', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: const LocationAccessOverlay(
          state: LocationAccessOverlayState.permissionDeniedForever,
          appName: 'EasyRide',
          onOpenAppSettings: _noop,
          onTryAgain: _noop,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Open App Settings'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Open Location Settings'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.byType(Icon),
      ),
      findsNothing,
    );
    expect(
      find.descendant(of: find.byType(TextButton), matching: find.byType(Icon)),
      findsNothing,
    );
  });

  testWidgets('expands action buttons cleanly at 2.0x text scale on 320px', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: const MediaQuery(
          data: MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2),
          ),
          child: LocationAccessOverlay(
            state: LocationAccessOverlayState.serviceDisabled,
            appName: 'EasyRide',
            onOpenLocationSettings: _noop,
            onTryAgain: _noop,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Open Location Settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
