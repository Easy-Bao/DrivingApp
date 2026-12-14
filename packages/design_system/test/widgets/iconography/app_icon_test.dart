import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AppIcon renders one solid glyph without a backing layer', (
    tester,
  ) async {
    const tint = Color(0xFF1E293B);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AppIcon(AppIcons.tuktuk, size: 28, color: tint),
      ),
    );

    expect(find.byIcon(AppIcons.tuktuk), findsOneWidget);
    expect(find.byType(Stack), findsNothing);
    expect(find.byType(RichText), findsOneWidget);

    final icon = tester.widget<Icon>(find.byType(Icon));
    expect(icon.size, 28);
    expect(icon.color, tint);
  });

  testWidgets('AppIcon inherits color and size from IconTheme', (tester) async {
    const themeColor = Color(0xFFF59E0B);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: IconTheme(
          data: IconThemeData(color: themeColor, size: 22),
          child: AppIcon(AppIcons.route),
        ),
      ),
    );

    final text = tester.widget<RichText>(find.byType(RichText));
    final style = (text.text as TextSpan).style;
    expect(style?.fontSize, 22);
    expect(style?.color, themeColor);
  });

  test('no icon ships a duotone secondary glyph', () {
    for (final MapEntry(key: name, value: icon) in AppIcons.all.entries) {
      expect(AppIcons.secondaryOf(icon), isNull, reason: name);
    }
  });
}
