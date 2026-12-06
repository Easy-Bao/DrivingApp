import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _transitionKey = ValueKey<String>('transition');

void main() {
  final route = PageRouteBuilder<void>(
    pageBuilder: (_, _, _) => const SizedBox.shrink(),
  );

  Widget host(
    Animation<double> animation, {
    bool disableAnimations = false,
    int? rebuild,
  }) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Builder(
          builder: (context) => KeyedSubtree(
            key: _transitionKey,
            child: AppTransitions.push.toLeft.builder(
              route,
              context,
              animation,
              const AlwaysStoppedAnimation<double>(0),
              Text('page ${rebuild ?? 0}'),
            ),
          ),
        ),
      ),
    );
  }

  bool hasShadow(WidgetTester tester) => tester
      .widgetList<DecoratedBox>(
        find.descendant(
          of: find.byKey(_transitionKey),
          matching: find.byType(DecoratedBox),
        ),
      )
      .any(
        (box) =>
            (box.decoration as BoxDecoration?)?.boxShadow?.isNotEmpty ?? false,
      );

  testWidgets('shows the edge shadow only while the page slides', (
    tester,
  ) async {
    final controller = AnimationController(
      vsync: const TestVSync(),
      duration: const Duration(milliseconds: 100),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(host(controller));
    controller.forward();
    await tester.pump();
    expect(hasShadow(tester), isTrue);

    await tester.pump(const Duration(milliseconds: 150));
    expect(controller.isCompleted, isTrue);
    expect(hasShadow(tester), isFalse);
  });

  testWidgets('keeps one listener on the route animation across rebuilds', (
    tester,
  ) async {
    final animation = _CountingAnimation();

    await tester.pumpWidget(host(animation, rebuild: 1));
    final listenersAfterFirstBuild = animation.listeners;
    await tester.pumpWidget(host(animation, rebuild: 2));
    await tester.pumpWidget(host(animation, rebuild: 3));

    expect(animation.listeners, listenersAfterFirstBuild);
  });

  testWidgets('skips the slide when animations are turned off', (tester) async {
    await tester.pumpWidget(
      host(const AlwaysStoppedAnimation<double>(0), disableAnimations: true),
    );

    expect(
      find.descendant(
        of: find.byKey(_transitionKey),
        matching: find.byType(SlideTransition),
      ),
      findsNothing,
    );
    expect(find.text('page 0'), findsOneWidget);
  });
}

class _CountingAnimation extends Animation<double>
    with AnimationLocalListenersMixin, AnimationLocalStatusListenersMixin {
  int listeners = 0;

  @override
  double get value => 0.5;

  @override
  AnimationStatus get status => AnimationStatus.forward;

  @override
  void didRegisterListener() => listeners++;

  @override
  void didUnregisterListener() => listeners--;
}
