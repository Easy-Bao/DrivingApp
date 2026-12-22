import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
    theme: AppTheme.main,
    home: Scaffold(body: child),
  );

  testWidgets('shows the action only when it can run', (tester) async {
    await tester.pumpWidget(
      host(
        const AppEmptyView(
          title: 'No trips yet',
          message: 'Trips will appear here.',
          actionLabel: 'Show all trips',
        ),
      ),
    );
    expect(find.text('Show all trips'), findsNothing);

    var taps = 0;
    await tester.pumpWidget(
      host(
        AppEmptyView(
          title: 'No trips yet',
          message: 'Trips will appear here.',
          actionLabel: 'Show all trips',
          onAction: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Show all trips'));
    expect(taps, 1);
  });

  testWidgets('scrolls instead of overflowing when space is short', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 320,
            height: 120,
            child: AppEmptyView(
              icon: AppIcons.messageCircle,
              title: 'No messages yet',
              message: 'Send a message to start the conversation.',
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Send a message to start the conversation.'),
      40,
      scrollable: find.byType(Scrollable),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaves the decorative icon out of the reading order', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const AppEmptyView(
          icon: AppIcons.route,
          title: 'No trips yet',
          message: 'Trips will appear here.',
        ),
      ),
    );

    expect(find.byType(AppIconTile), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppIconTile),
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
  });
}
