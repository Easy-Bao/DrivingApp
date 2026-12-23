import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget tile) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(body: tile),
    ),
  );

  testWidgets('shows who rated, when, the stars and the comment', (
    tester,
  ) async {
    await pump(
      tester,
      const AppReviewTile(
        authorName: 'Bea S.',
        rating: 3.5,
        comment: 'On time.',
        dateLabel: 'Dec 20, 2026',
      ),
    );

    expect(find.text('Bea S.'), findsOneWidget);
    expect(find.text('Dec 20, 2026'), findsOneWidget);
    expect(find.text('On time.'), findsOneWidget);
    expect(find.bySemanticsLabel('3.5 out of 5 stars'), findsOneWidget);
    final icons = tester
        .widgetList<AppIcon>(find.byType(AppIcon))
        .map((icon) => icon.icon)
        .toList();
    expect(icons, [
      AppIcons.starFilled,
      AppIcons.starFilled,
      AppIcons.starFilled,
      AppIcons.starHalf,
      AppIcons.starFilled,
    ]);
  });

  testWidgets('leaves no gap for a rating without a comment', (tester) async {
    await pump(tester, const AppReviewTile(authorName: 'Bea S.', rating: 5));
    final withoutComment = tester.getSize(find.byType(AppReviewTile)).height;
    await pump(
      tester,
      const AppReviewTile(authorName: 'Bea S.', rating: 5, comment: 'Good.'),
    );
    expect(
      tester.getSize(find.byType(AppReviewTile)).height,
      greaterThan(withoutComment),
    );
  });
}
