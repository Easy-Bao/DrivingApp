import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('exposes the approved default semantic palette', () {
    final theme = AppTheme.main;
    final scheme = theme.colorScheme;
    final semantic = theme.extension<AppSemanticColors>();

    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, const Color(0xFFFFFFFF));
    expect(scheme.surface, const Color(0xFFFFFFFF));
    expect(scheme.primary, const Color(0xFF090D16));
    expect(scheme.onSurface, const Color(0xFF090D16));
    expect(scheme.secondary, const Color(0xFF1E293B));
    expect(scheme.tertiary, const Color(0xFF1E293B));
    expect(scheme.tertiaryContainer, const Color(0xFFF1F5F9));
    expect(scheme.onSurfaceVariant, const Color(0xFF5A697D));
    expect(scheme.error, const Color(0xFFC42F2F));
    expect(semantic, AppSemanticColors.defaults);
    expect(_contrast(scheme.onSurface, scheme.surface), greaterThan(4.5));
    expect(
      _contrast(scheme.onSurfaceVariant, scheme.surface),
      greaterThan(4.5),
    );
    expect(_contrast(semantic!.onSuccess, semantic.success), greaterThan(4.5));
    expect(
      _contrast(semantic.onSuccessContainer, semantic.successContainer),
      greaterThan(4.5),
    );
    expect(_contrast(semantic.onWarning, semantic.warning), greaterThan(4.5));
    expect(
      _contrast(semantic.onWarningContainer, semantic.warningContainer),
      greaterThan(4.5),
    );
    expect(
      _contrast(semantic.onInfoContainer, semantic.infoContainer),
      greaterThan(4.5),
    );
  });

  test(
    'exposes the balanced type scale and wires ProductSans across themes',
    () {
      final theme = AppTheme.main;
      expect(theme.textTheme.displayLarge?.fontWeight, AppFontWeight.strong);
      expect(theme.textTheme.headlineLarge?.fontSize, 32);
      expect(theme.textTheme.headlineLarge?.fontWeight, AppFontWeight.strong);
      expect(theme.textTheme.titleLarge?.fontSize, 20);
      expect(theme.textTheme.titleLarge?.fontWeight, AppFontWeight.strong);
      expect(theme.textTheme.titleMedium?.fontSize, 16);
      expect(theme.textTheme.titleMedium?.fontWeight, AppFontWeight.strong);
      expect(theme.textTheme.titleSmall?.fontWeight, AppFontWeight.strong);
      expect(theme.textTheme.bodyMedium?.fontSize, 14);
      expect(theme.textTheme.bodySmall?.fontSize, 13);
      expect(theme.textTheme.labelLarge?.fontSize, 14);
      expect(theme.textTheme.labelLarge?.fontWeight, AppFontWeight.strong);

      const family = AppTypography.resolvedFontFamily;
      expect(theme.textTheme.bodyMedium?.fontFamily, family);
      expect(theme.textTheme.titleLarge?.fontFamily, family);
      expect(theme.appBarTheme.titleTextStyle?.fontFamily, family);
      const fallback = ['packages/design_system/PesoSign'];
      expect(theme.textTheme.bodyMedium?.fontFamilyFallback, fallback);
      expect(theme.textTheme.titleLarge?.fontFamilyFallback, fallback);
      expect(
        theme.snackBarTheme.contentTextStyle?.fontFamilyFallback,
        fallback,
      );
      expect(
        theme.filledButtonTheme.style?.textStyle
            ?.resolve({})
            ?.fontFamilyFallback,
        fallback,
      );
      expect(theme.snackBarTheme.contentTextStyle?.fontFamily, family);
      expect(
        theme.snackBarTheme.contentTextStyle?.fontWeight,
        AppFontWeight.regular,
      );
      expect(theme.chipTheme.labelStyle?.fontFamily, family);
      expect(theme.inputDecorationTheme.labelStyle?.fontFamily, family);
      expect(
        theme.inputDecorationTheme.labelStyle?.fontWeight,
        AppFontWeight.regular,
      );
      expect(
        theme.filledButtonTheme.style?.textStyle?.resolve({})?.fontFamily,
        family,
      );
      expect(
        theme.filledButtonTheme.style?.textStyle?.resolve({})?.fontWeight,
        AppFontWeight.strong,
      );
      expect(
        theme.outlinedButtonTheme.style?.textStyle?.resolve({})?.fontFamily,
        family,
      );
      expect(
        theme.outlinedButtonTheme.style?.textStyle?.resolve({})?.fontWeight,
        AppFontWeight.strong,
      );
      expect(
        theme.elevatedButtonTheme.style?.textStyle?.resolve({})?.fontWeight,
        AppFontWeight.strong,
      );
      expect(
        theme.textButtonTheme.style?.textStyle?.resolve({})?.fontWeight,
        AppFontWeight.strong,
      );
    },
  );

  test('uses only the weights Product Sans is bundled with', () {
    const text = AppTypography.textTheme;
    final styles = [
      text.displayLarge,
      text.displayMedium,
      text.displaySmall,
      text.headlineLarge,
      text.headlineMedium,
      text.headlineSmall,
      text.titleLarge,
      text.titleMedium,
      text.titleSmall,
      text.bodyLarge,
      text.bodyMedium,
      text.bodySmall,
      text.labelLarge,
      text.labelMedium,
      text.labelSmall,
    ];
    final bundled = RegExp(r'weight: (\d+)')
        .allMatches(File('pubspec.yaml').readAsStringSync())
        .map((match) => int.parse(match.group(1)!))
        .toSet();

    expect(bundled, {AppFontWeight.regular.value, AppFontWeight.strong.value});
    for (final style in styles) {
      expect(bundled, contains(style?.fontWeight?.value));
    }
  });

  test('keeps icon controls at the shared touch target', () {
    final style = AppTheme.main.iconButtonTheme.style!;

    expect(style.minimumSize?.resolve({}), const Size.square(48));
    expect(style.tapTargetSize, MaterialTapTargetSize.padded);
  });

  testWidgets('keeps the active tab capsule visible in default mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: AppFloatingTabBar(
              destinations: const [
                AppTabDestination(icon: Icons.home, label: 'Home'),
                AppTabDestination(icon: Icons.person, label: 'Account'),
              ],
              selectedIndex: 0,
              onDestinationSelected: (_) {},
              itemKeyPrefix: 'tab',
              indicatorKey: 'indicator',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scheme = AppTheme.main.colorScheme;
    final tabBar = find.byType(AppFloatingTabBar);
    final tabContainer = tester.widget<Container>(
      find.descendant(of: tabBar, matching: find.byType(Container)),
    );
    final tabColor = (tabContainer.decoration! as BoxDecoration).color;
    final indicator = tester.widget<SwipeActiveTabIndicator>(
      find.byType(SwipeActiveTabIndicator),
    );

    expect(tabColor, scheme.surface);
    expect(indicator.color, scheme.surfaceContainerHighest);
    expect(indicator.color, const Color(0xFFF1F5F9));
    expect(indicator.color, isNot(tabColor));
  });
}

double _contrast(Color foreground, Color background) {
  final lighter = foreground.computeLuminance() + 0.05;
  final darker = background.computeLuminance() + 0.05;
  return lighter > darker ? lighter / darker : darker / lighter;
}
