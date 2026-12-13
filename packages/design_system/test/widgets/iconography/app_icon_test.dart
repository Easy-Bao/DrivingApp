import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'AppIcon renders primary Icon and 30% opacity duotone secondary layer',
    (tester) async {
      const tint = Color(0xFF1E293B);
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: AppIcon(AppIcons.tuktuk, size: 28, color: tint),
        ),
      );

      expect(find.byIcon(AppIcons.tuktuk), findsOneWidget);
      expect(find.byType(Icon), findsOneWidget);

      final secondary = AppIcons.secondaryOf(AppIcons.tuktuk)!;
      final secondaryChar = String.fromCharCode(secondary.codePoint);
      final secondaryRichText = tester
          .widgetList<RichText>(find.byType(RichText))
          .firstWhere((w) => (w.text as TextSpan).text == secondaryChar);

      final span = secondaryRichText.text as TextSpan;
      expect(span.style?.fontSize, 28);
      expect(span.style?.color?.a, closeTo(0.30, 0.01));
    },
  );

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

    final secondary = AppIcons.secondaryOf(AppIcons.route)!;
    final secondaryChar = String.fromCharCode(secondary.codePoint);
    final secondaryRichText = tester
        .widgetList<RichText>(find.byType(RichText))
        .firstWhere((w) => (w.text as TextSpan).text == secondaryChar);

    final span = secondaryRichText.text as TextSpan;
    expect(span.style?.fontSize, 22);
    expect(span.style?.color?.a, closeTo(0.30, 0.01));
  });

  testWidgets('AppIcon falls back to plain Icon for non-AppIcons IconData', (
    tester,
  ) async {
    const customIcon = IconData(0xe999, fontFamily: 'Custom');
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AppIcon(customIcon, size: 20),
      ),
    );

    expect(find.byIcon(customIcon), findsOneWidget);
    expect(find.byType(Stack), findsNothing);
  });
}
