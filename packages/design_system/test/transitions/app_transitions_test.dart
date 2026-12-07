import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('push transitions enter from their configured side', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            const animation = AlwaysStoppedAnimation<double>(0);
            final leftTransition =
                const AppTransitionPage<void>.push(child: SizedBox.expand())
                    .buildTransition(
                      context,
                      animation,
                      animation,
                      const SizedBox.expand(),
                    );
            final rightTransition =
                const AppTransitionPage<void>.push(
                  fromRight: false,
                  child: SizedBox.expand(),
                ).buildTransition(
                  context,
                  animation,
                  animation,
                  const SizedBox.expand(),
                );

            return Row(
              children: [
                Expanded(
                  child: KeyedSubtree(
                    key: const ValueKey<String>('left-transition'),
                    child: leftTransition,
                  ),
                ),
                Expanded(
                  child: KeyedSubtree(
                    key: const ValueKey<String>('right-transition'),
                    child: rightTransition,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );

    final leftSlides = tester
        .widgetList<SlideTransition>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('left-transition')),
            matching: find.byType(SlideTransition),
          ),
        )
        .toList();
    final rightSlides = tester
        .widgetList<SlideTransition>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('right-transition')),
            matching: find.byType(SlideTransition),
          ),
        )
        .toList();

    expect(leftSlides.last.position.value, const Offset(1, 0));
    expect(rightSlides.last.position.value, const Offset(-1, 0));
  });
}
