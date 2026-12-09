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

    testWidgets('restores scale once a scroll starts under the finger', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                for (var i = 0; i < 30; i++)
                  AppPressable(
                    key: ValueKey<int>(i),
                    child: const SizedBox(height: 64),
                  ),
              ],
            ),
          ),
        ),
      );

      final row = find.byKey(const ValueKey<int>(1));
      final gesture = await tester.startGesture(tester.getCenter(row));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      ScaleTransition transition() => tester.widget<ScaleTransition>(
        find.descendant(of: row, matching: find.byType(ScaleTransition)),
      );
      expect(transition().scale.value, lessThan(1.0));

      await gesture.moveBy(const Offset(0, -40));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(transition().scale.value, closeTo(1.0, 1e-6));

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('holds resting scale under reduced motion', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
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
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppPressable)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      final transition = tester.widget<ScaleTransition>(
        find.descendant(
          of: find.byType(AppPressable),
          matching: find.byType(ScaleTransition),
        ),
      );
      expect(transition.scale.value, closeTo(1.0, 1e-6));

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets(
      'preserves child state when enabled or reduced motion toggles',
      (tester) async {
        var initCount = 0;

        Widget buildHarness({
          required bool enabled,
          required bool disableAnimations,
        }) {
          return MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: disableAnimations),
              child: Scaffold(
                body: Center(
                  child: AppPressable(
                    enabled: enabled,
                    child: _StatefulProbe(onInit: () => initCount++),
                  ),
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(
          buildHarness(enabled: true, disableAnimations: false),
        );
        expect(initCount, 1);

        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(AppPressable)),
        );
        await tester.pump(const Duration(milliseconds: 60));

        await tester.pumpWidget(
          buildHarness(enabled: false, disableAnimations: false),
        );
        await tester.pumpAndSettle();
        expect(initCount, 1);

        final transition = tester.widget<ScaleTransition>(
          find.descendant(
            of: find.byType(AppPressable),
            matching: find.byType(ScaleTransition),
          ),
        );
        expect(transition.scale.value, closeTo(1.0, 1e-6));

        await tester.pumpWidget(
          buildHarness(enabled: true, disableAnimations: true),
        );
        await tester.pumpAndSettle();
        expect(initCount, 1);

        await gesture.up();
      },
    );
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

    testWidgets(
      'starts at resting opacity and scale under reduced motion and preserves child state',
      (tester) async {
        var initCount = 0;

        Widget buildHarness({required bool disableAnimations}) {
          return MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: disableAnimations),
              child: Scaffold(
                body: AppEntranceTransition(
                  child: _StatefulProbe(onInit: () => initCount++),
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(buildHarness(disableAnimations: true));

        final scale = tester.widget<ScaleTransition>(
          find.descendant(
            of: find.byType(AppEntranceTransition),
            matching: find.byType(ScaleTransition),
          ),
        );
        final fade = tester.widget<FadeTransition>(
          find.descendant(
            of: find.byType(AppEntranceTransition),
            matching: find.byType(FadeTransition),
          ),
        );
        expect(scale.scale.value, closeTo(1.0, 1e-6));
        expect(fade.opacity.value, closeTo(1.0, 1e-6));
        expect(initCount, 1);

        await tester.pumpWidget(buildHarness(disableAnimations: false));
        await tester.pumpAndSettle();
        expect(initCount, 1);
      },
    );
  });
}

class _StatefulProbe extends StatefulWidget {
  const _StatefulProbe({required this.onInit});

  final VoidCallback onInit;

  @override
  State<_StatefulProbe> createState() => _StatefulProbeState();
}

class _StatefulProbeState extends State<_StatefulProbe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => const SizedBox(width: 120, height: 48);
}
