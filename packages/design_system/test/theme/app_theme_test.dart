import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('exposes the approved default semantic palette', () {
    final theme = AppTheme.main;
    final scheme = theme.colorScheme;
    final semantic = theme.extension<AppSemanticColors>();

    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF8FAFC));
    expect(scheme.surface, const Color(0xFFFAFAFA));
    expect(scheme.primary, const Color(0xFF090D16));
    expect(scheme.onSurface, const Color(0xFF090D16));
    expect(scheme.secondary, const Color(0xFF1E293B));
    expect(scheme.onSurfaceVariant, const Color(0xFF64748B));
    expect(scheme.error, const Color(0xFFD64545));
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
      expect(theme.textTheme.displayLarge?.fontWeight, FontWeight.w700);
      expect(theme.textTheme.headlineLarge?.fontSize, 32);
      expect(theme.textTheme.headlineLarge?.fontWeight, FontWeight.w700);
      expect(theme.textTheme.titleLarge?.fontSize, 20);
      expect(theme.textTheme.titleLarge?.fontWeight, FontWeight.w600);
      expect(theme.textTheme.titleMedium?.fontSize, 16);
      expect(theme.textTheme.titleMedium?.fontWeight, FontWeight.w500);
      expect(theme.textTheme.titleSmall?.fontWeight, FontWeight.w500);
      expect(theme.textTheme.bodyMedium?.fontSize, 14);
      expect(theme.textTheme.bodySmall?.fontSize, 13);
      expect(theme.textTheme.labelLarge?.fontSize, 14);
      expect(theme.textTheme.labelLarge?.fontWeight, FontWeight.w500);

      const family = AppTypography.resolvedFontFamily;
      expect(theme.textTheme.bodyMedium?.fontFamily, family);
      expect(theme.textTheme.titleLarge?.fontFamily, family);
      expect(theme.appBarTheme.titleTextStyle?.fontFamily, family);
      expect(theme.snackBarTheme.contentTextStyle?.fontFamily, family);
      expect(theme.snackBarTheme.contentTextStyle?.fontWeight, FontWeight.w500);
      expect(theme.chipTheme.labelStyle?.fontFamily, family);
      expect(theme.inputDecorationTheme.labelStyle?.fontFamily, family);
      expect(
        theme.inputDecorationTheme.labelStyle?.fontWeight,
        FontWeight.w500,
      );
      expect(
        theme.filledButtonTheme.style?.textStyle?.resolve({})?.fontFamily,
        family,
      );
      expect(
        theme.filledButtonTheme.style?.textStyle?.resolve({})?.fontWeight,
        FontWeight.w500,
      );
      expect(
        theme.outlinedButtonTheme.style?.textStyle?.resolve({})?.fontFamily,
        family,
      );
      expect(
        theme.outlinedButtonTheme.style?.textStyle?.resolve({})?.fontWeight,
        FontWeight.w500,
      );
      expect(
        theme.elevatedButtonTheme.style?.textStyle?.resolve({})?.fontWeight,
        FontWeight.w500,
      );
      expect(
        theme.textButtonTheme.style?.textStyle?.resolve({})?.fontWeight,
        FontWeight.w500,
      );
    },
  );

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
