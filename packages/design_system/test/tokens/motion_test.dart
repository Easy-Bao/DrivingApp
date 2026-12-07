import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('AppMotion', () {
    test('UI motion durations stay within 300ms budget', () {
      expect(AppMotion.press.inMilliseconds, lessThanOrEqualTo(160));
      expect(AppMotion.fast.inMilliseconds, lessThanOrEqualTo(200));
      expect(AppMotion.medium.inMilliseconds, lessThanOrEqualTo(250));
      expect(AppMotion.standard.inMilliseconds, lessThanOrEqualTo(300));
      expect(AppMotion.route.inMilliseconds, lessThanOrEqualTo(300));
      expect(
        AppMotion.routeReverse.inMilliseconds,
        lessThan(AppMotion.route.inMilliseconds),
      );
    });

    test('scale tokens never collapse to zero', () {
      expect(AppMotion.pressScale, inInclusiveRange(0.95, 0.98));
      expect(AppMotion.enterScale, inInclusiveRange(0.90, 0.97));
      expect(AppMotion.subtleScale, inInclusiveRange(0.90, 0.97));
    });

    test('reverse curves match flipped forward curves', () {
      expect(
        AppMotion.easeOutReverse.transform(0.25),
        closeTo(AppMotion.easeOut.flipped.transform(0.25), 1e-6),
      );
      expect(
        AppMotion.drawerReverse.transform(0.25),
        closeTo(AppMotion.drawer.flipped.transform(0.25), 1e-6),
      );
    });

    testWidgets('resolveDuration returns zero when animations are disabled', (
      tester,
    ) async {
      late Duration defaultDuration;
      late Duration reducedDuration;

      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              Builder(
                builder: (context) {
                  defaultDuration = AppMotion.resolveDuration(
                    context,
                    AppMotion.medium,
                  );
                  return const SizedBox.shrink();
                },
              ),
              MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: Builder(
                  builder: (context) {
                    reducedDuration = AppMotion.resolveDuration(
                      context,
                      AppMotion.medium,
                    );
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
          ),
        ),
      );

      expect(defaultDuration, AppMotion.medium);
      expect(reducedDuration, Duration.zero);
    });
  });

  group('AppPressable', () {
    testWidgets('scales subtly on pointer down and restores on pointer up', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: AppPressable(
                child: ColoredBox(
                  color: Colors.transparent,
                  child: SizedBox(width: 120, height: 48),
                ),
              ),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppPressable)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      final pressedTransition = tester.widget<ScaleTransition>(
        find.descendant(
          of: find.byType(AppPressable),
          matching: find.byType(ScaleTransition),
        ),
      );
      expect(pressedTransition.scale.value, lessThan(1.0));
      expect(
        pressedTransition.scale.value,
        greaterThanOrEqualTo(AppMotion.pressScale),
      );

      await gesture.up();
      await tester.pumpAndSettle();

      expect(pressedTransition.scale.value, closeTo(1.0, 1e-6));
    });

    testWidgets('skips scale transition under reduced motion', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: Center(
                child: AppPressable(child: SizedBox(width: 120, height: 48)),
              ),
            ),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(AppPressable),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );
    });
  });

  group('AppEntranceTransition', () {
    testWidgets('fades and scales from non-zero scale into resting state', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppEntranceTransition(child: Text('Done'))),
        ),
      );

      final scale = tester.widget<ScaleTransition>(
        find.descendant(
          of: find.byType(AppEntranceTransition),
          matching: find.byType(ScaleTransition),
        ),
      );
      expect(scale.scale.value, closeTo(AppMotion.subtleScale, 1e-6));

      await tester.pumpAndSettle();
      expect(scale.scale.value, closeTo(1.0, 1e-6));
    });

    testWidgets('renders child directly when reduced motion is enabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(body: AppEntranceTransition(child: Text('Done'))),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(AppEntranceTransition),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(AppEntranceTransition),
          matching: find.byType(FadeTransition),
        ),
        findsNothing,
      );
      expect(find.text('Done'), findsOneWidget);
    });
  });
}
