import 'package:driver/src/features/active_ride/presentation/widgets/ride_confirmation_slider.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('completing a trip requires a deliberate slide', (tester) async {
    var progress = 0.0;
    var completionCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) => RideConfirmationSlider(
                label: 'Slide to complete trip',
                releaseLabel: 'Release to complete',
                processingLabel: 'Completing trip…',
                hint: 'Swipe right to complete the trip.',
                isProcessing: false,
                progress: progress,
                onProgressChanged: (value) => setState(() => progress = value),
                onConfirmed: () => completionCount++,
              ),
            ),
          ),
        ),
      ),
    );

    final semantics = tester.ensureSemantics();
    final thumb = find.byIcon(LucideIcons.chevron_right);
    final slider = find.byKey(
      const ValueKey<String>('ride-confirmation-slider'),
    );
    final semanticsNode = tester.getSemantics(
      find.bySemanticsLabel('Slide to complete trip'),
    );

    expect(semanticsNode.flagsCollection.isSlider, isTrue);
    expect(find.text('Slide to complete trip'), findsOneWidget);

    await tester.tap(thumb);
    await tester.pump();
    expect(completionCount, 0);

    final travel =
        tester.getSize(slider).width - RideConfirmationSlider.thumbSize;
    await tester.timedDrag(
      thumb,
      Offset(travel * 0.5, 0),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
    expect(progress, 0);
    expect(completionCount, 0);

    await tester.timedDrag(
      thumb,
      Offset(travel * 0.9, 0),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
    expect(completionCount, 1);
    semantics.dispose();
  });

  testWidgets('a screen reader double tap confirms in one action', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var progress = 0.0;
    var completionCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) => RideConfirmationSlider(
                label: 'Slide to complete trip',
                releaseLabel: 'Release to complete',
                processingLabel: 'Completing trip…',
                hint: 'Swipe right to complete the trip.',
                isProcessing: false,
                progress: progress,
                onProgressChanged: (value) => setState(() => progress = value),
                onConfirmed: () => completionCount++,
              ),
            ),
          ),
        ),
      ),
    );

    tester.semantics.tap(find.semantics.byLabel('Slide to complete trip'));
    await tester.pump();

    expect(completionCount, 1);
    expect(progress, 1);
    semantics.dispose();
  });

  testWidgets('release label aligns strictly with confirmationThreshold', (
    tester,
  ) async {
    Future<void> pumpAt(double value) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: RideConfirmationSlider(
                label: 'Slide to complete trip',
                releaseLabel: 'Release to complete',
                processingLabel: 'Completing trip…',
                hint: 'Swipe right to complete the trip.',
                isProcessing: false,
                progress: value,
                onProgressChanged: (_) {},
                onConfirmed: () {},
              ),
            ),
          ),
        ),
      );
    }

    await pumpAt(0.82);
    expect(find.text('Slide to complete trip'), findsOneWidget);
    expect(find.text('Release to complete'), findsNothing);

    await pumpAt(RideConfirmationSlider.confirmationThreshold);
    expect(find.text('Release to complete'), findsOneWidget);
  });

  testWidgets('semantic increase cancels an in-flight snap-back animation', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var progress = 0.0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) => RideConfirmationSlider(
                label: 'Slide to complete trip',
                releaseLabel: 'Release to complete',
                processingLabel: 'Completing trip…',
                hint: 'Swipe right to complete the trip.',
                isProcessing: false,
                progress: progress,
                onProgressChanged: (value) => setState(() => progress = value),
                onConfirmed: () {},
              ),
            ),
          ),
        ),
      ),
    );

    final thumb = find.byIcon(LucideIcons.chevron_right);
    final slider = find.byKey(
      const ValueKey<String>('ride-confirmation-slider'),
    );
    final travel =
        tester.getSize(slider).width - RideConfirmationSlider.thumbSize;

    final gesture = await tester.startGesture(tester.getCenter(thumb));
    await gesture.moveBy(Offset(travel * 0.5, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 50));

    tester.semantics.increase(find.semantics.byLabel('Slide to complete trip'));
    await tester.pumpAndSettle();

    expect(progress, greaterThan(0.3));
    semantics.dispose();
  });

  group('fling to confirm', () {
    Future<(int Function(), double)> pumpSlider(WidgetTester tester) async {
      var progress = 0.0;
      var completionCount = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: StatefulBuilder(
                builder: (context, setState) => RideConfirmationSlider(
                  label: 'Slide to complete trip',
                  releaseLabel: 'Release to complete',
                  processingLabel: 'Completing trip…',
                  hint: 'Swipe right to complete the trip.',
                  isProcessing: false,
                  progress: progress,
                  onProgressChanged: (value) =>
                      setState(() => progress = value),
                  onConfirmed: () => completionCount++,
                ),
              ),
            ),
          ),
        ),
      );
      final travel =
          tester
              .getSize(
                find.byKey(const ValueKey<String>('ride-confirmation-slider')),
              )
              .width -
          RideConfirmationSlider.thumbSize;
      return (() => completionCount, travel);
    }

    testWidgets('a fast flick that stops short of 80% does not confirm', (
      tester,
    ) async {
      final (completions, travel) = await pumpSlider(tester);
      await tester.fling(
        find.byIcon(LucideIcons.chevron_right),
        Offset(travel * 0.72 + kTouchSlop, 0),
        1500,
      );
      await tester.pumpAndSettle();
      expect(completions(), 0);
    });

    testWidgets('a fast flick past 80% confirms before the release point', (
      tester,
    ) async {
      final (completions, travel) = await pumpSlider(tester);
      await tester.fling(
        find.byIcon(LucideIcons.chevron_right),
        Offset(travel * 0.82 + kTouchSlop, 0),
        1500,
      );
      await tester.pumpAndSettle();
      expect(completions(), 1);
    });
  });
}
