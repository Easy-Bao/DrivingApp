import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('push transition slides from the configured horizontal edge', (
    tester,
  ) async {
    const pushRightPage = AppTransitionPage<void>.push(
      child: SizedBox.expand(),
    );
    const pushLeftPage = AppTransitionPage<void>.push(
      fromRight: false,
      child: SizedBox.expand(),
    );

    expect(pushRightPage.transitionKind, AppPageTransitionKind.push);
    expect(pushRightPage.transitionDuration, AppTransitions.pushDuration);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            const animation = AlwaysStoppedAnimation<double>(0);
            return Row(
              children: [
                Expanded(
                  child: KeyedSubtree(
                    key: const ValueKey<String>('push-right'),
                    child: pushRightPage.buildTransition(
                      context,
                      animation,
                      animation,
                      pushRightPage.child,
                    ),
                  ),
                ),
                Expanded(
                  child: KeyedSubtree(
                    key: const ValueKey<String>('push-left'),
                    child: pushLeftPage.buildTransition(
                      context,
                      animation,
                      animation,
                      pushLeftPage.child,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );

    final rightSlides = tester
        .widgetList<SlideTransition>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('push-right')),
            matching: find.byType(SlideTransition),
          ),
        )
        .toList();
    final leftSlides = tester
        .widgetList<SlideTransition>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('push-left')),
            matching: find.byType(SlideTransition),
          ),
        )
        .toList();

    expect(rightSlides.last.position.value, const Offset(1, 0));
    expect(leftSlides.last.position.value, const Offset(-1, 0));
  });

  testWidgets('fade transition renders FadeTransition without sliding', (
    tester,
  ) async {
    const fadePage = AppTransitionPage<void>.fade(child: Text('Search'));

    expect(fadePage.transitionKind, AppPageTransitionKind.fade);
    expect(fadePage.transitionDuration, AppTransitions.fadeDuration);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => KeyedSubtree(
            key: const ValueKey<String>('fade-host'),
            child: fadePage.buildTransition(
              context,
              const AlwaysStoppedAnimation<double>(0.5),
              const AlwaysStoppedAnimation<double>(0),
              fadePage.child,
            ),
          ),
        ),
      ),
    );

    final scope = find.byKey(const ValueKey<String>('fade-host'));
    expect(
      find.descendant(of: scope, matching: find.byType(SlideTransition)),
      findsNothing,
    );
    final fade = tester.widget<FadeTransition>(
      find.descendant(of: scope, matching: find.byType(FadeTransition)),
    );
    expect(
      fade.opacity.value,
      closeTo(Curves.easeOutCubic.transform(0.5), 1e-6),
    );
  });

  testWidgets('modal transition slides up from the bottom edge', (
    tester,
  ) async {
    const modalPage = AppTransitionPage<void>.modal(child: Text('Modal'));

    expect(modalPage.transitionKind, AppPageTransitionKind.modal);
    expect(modalPage.transitionDuration, AppTransitions.modalDuration);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => KeyedSubtree(
            key: const ValueKey<String>('modal-host'),
            child: modalPage.buildTransition(
              context,
              const AlwaysStoppedAnimation<double>(0),
              const AlwaysStoppedAnimation<double>(0),
              modalPage.child,
            ),
          ),
        ),
      ),
    );

    final slide = tester.widget<SlideTransition>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('modal-host')),
        matching: find.byType(SlideTransition),
      ),
    );
    expect(slide.position.value, const Offset(0, 1));
  });

  testWidgets(
    'none transition uses zero duration and skips transition widgets',
    (tester) async {
      const nonePage = AppTransitionPage<void>.none(child: Text('Instant'));

      expect(nonePage.transitionKind, AppPageTransitionKind.none);
      expect(nonePage.transitionDuration, Duration.zero);
      expect(nonePage.reverseTransitionDuration, Duration.zero);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => KeyedSubtree(
              key: const ValueKey<String>('none-host'),
              child: nonePage.buildTransition(
                context,
                const AlwaysStoppedAnimation<double>(0.5),
                const AlwaysStoppedAnimation<double>(0),
                nonePage.child,
              ),
            ),
          ),
        ),
      );

      final scope = find.byKey(const ValueKey<String>('none-host'));
      expect(
        find.descendant(of: scope, matching: find.byType(SlideTransition)),
        findsNothing,
      );
      expect(
        find.descendant(of: scope, matching: find.byType(FadeTransition)),
        findsNothing,
      );
      expect(find.text('Instant'), findsOneWidget);
    },
  );

  testWidgets('disables modal and fade motion when animations are turned off', (
    tester,
  ) async {
    const fadePage = AppTransitionPage<void>.fade(child: Text('Fade'));
    const modalPage = AppTransitionPage<void>.modal(child: Text('Modal'));

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) => KeyedSubtree(
              key: const ValueKey<String>('disabled-motion-host'),
              child: Column(
                children: [
                  fadePage.buildTransition(
                    context,
                    const AlwaysStoppedAnimation<double>(0.5),
                    const AlwaysStoppedAnimation<double>(0),
                    fadePage.child,
                  ),
                  modalPage.buildTransition(
                    context,
                    const AlwaysStoppedAnimation<double>(0.5),
                    const AlwaysStoppedAnimation<double>(0),
                    modalPage.child,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final scope = find.byKey(const ValueKey<String>('disabled-motion-host'));
    expect(
      find.descendant(of: scope, matching: find.byType(FadeTransition)),
      findsNothing,
    );
    expect(
      find.descendant(of: scope, matching: find.byType(SlideTransition)),
      findsNothing,
    );
    expect(find.text('Fade'), findsOneWidget);
    expect(find.text('Modal'), findsOneWidget);
  });

  testWidgets(
    'wraps page content in route-scoped semantics for every transition kind',
    (tester) async {
      final pages = <AppTransitionPage<void>>[
        const AppTransitionPage<void>.push(child: Text('Push page')),
        const AppTransitionPage<void>.fade(child: Text('Fade page')),
        const AppTransitionPage<void>.modal(child: Text('Modal page')),
        const AppTransitionPage<void>.none(child: Text('None page')),
      ];

      const innerNavigatorKey = ValueKey<String>('transition-route-navigator');

      for (final page in pages) {
        final label = (page.child as Text).data!;
        await tester.pumpWidget(
          MaterialApp(
            home: Navigator(
              key: innerNavigatorKey,
              pages: [page],
              onDidRemovePage: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final innerRouteSemantics = tester
            .widgetList<Semantics>(
              find.descendant(
                of: find.byKey(innerNavigatorKey),
                matching: find.ancestor(
                  of: find.text(label),
                  matching: find.byType(Semantics),
                ),
              ),
            )
            .where(
              (widget) =>
                  widget.properties.scopesRoute == true &&
                  widget.explicitChildNodes,
            );
        expect(
          innerRouteSemantics,
          hasLength(1),
          reason: 'Expected route-scoped Semantics for ${page.transitionKind}',
        );
        expect(innerRouteSemantics.single.child, same(page.child));
      }
    },
  );
}
