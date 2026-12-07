import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/home/presentation/widgets/saved_place_quick_actions.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';

void main() {
  testWidgets('renders every saved place with only the default active', (
    WidgetTester tester,
  ) async {
    SavedPlace? tappedPlace;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: SavedPlaceQuickActions(
            places: const [
              SavedPlace(
                label: 'Home',
                iconName: 'house',
                isDefault: true,
                latitude: 14.6,
                longitude: 120.98,
              ),
              SavedPlace(
                label: 'Near Bathroom',
                iconName: 'map_pin',
                latitude: 14.61,
                longitude: 120.99,
              ),
              SavedPlace(
                label: 'Work',
                iconName: 'briefcase',
                latitude: 14.62,
                longitude: 121.0,
              ),
            ],
            onPlaceTap: (place) => tappedPlace = place,
            onAddPlace: () {},
          ),
        ),
      ),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Near Bathroom'), findsOneWidget);
    expect(find.text('Work'), findsOneWidget);
    expect(find.text('Add place'), findsOneWidget);
    expect(find.byType(Hero), findsNothing);
    expect(find.byType(AnimatedContainer), findsNWidgets(3));

    final chips = find.byType(AnimatedContainer);
    final firstDecoration =
        tester.widget<AnimatedContainer>(chips.at(0)).decoration
            as BoxDecoration;
    final secondDecoration =
        tester.widget<AnimatedContainer>(chips.at(1)).decoration
            as BoxDecoration;
    expect(firstDecoration.color, AppTheme.main.colorScheme.primary);
    expect(secondDecoration.color, AppTheme.main.colorScheme.surface);

    await tester.tap(find.text('Home'));
    expect(tappedPlace?.label, 'Home');

    for (final ink in tester.widgetList<InkWell>(find.byType(InkWell))) {
      expect(ink.enableFeedback, isFalse);
      expect(ink.splashFactory, NoSplash.splashFactory);
      expect(
        ink.overlayColor?.resolve({WidgetState.pressed}),
        Colors.transparent,
      );
      expect(
        ink.overlayColor?.resolve({WidgetState.focused}),
        isNot(Colors.transparent),
      );
    }
  });

  testWidgets('moves a newly selected default to the first chip', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: SavedPlaceQuickActions(
            places: const [
              SavedPlace(
                label: 'Home',
                iconName: 'house',
                latitude: 14.6,
                longitude: 120.98,
              ),
              SavedPlace(
                label: 'Near Bathroom',
                iconName: 'map_pin',
                isDefault: true,
                latitude: 14.61,
                longitude: 120.99,
              ),
            ],
            onPlaceTap: (_) {},
            onAddPlace: () {},
          ),
        ),
      ),
    );

    final nearBathroom = find.text('Near Bathroom');
    final home = find.text('Home');
    expect(
      tester.getTopLeft(nearBathroom).dx,
      lessThan(tester.getTopLeft(home).dx),
    );

    final firstDecoration =
        tester
                .widget<AnimatedContainer>(find.byType(AnimatedContainer).at(0))
                .decoration
            as BoxDecoration;
    final secondDecoration =
        tester
                .widget<AnimatedContainer>(find.byType(AnimatedContainer).at(1))
                .decoration
            as BoxDecoration;
    expect(firstDecoration.color, AppTheme.main.colorScheme.primary);
    expect(secondDecoration.color, AppTheme.main.colorScheme.surface);
  });

  testWidgets('ellipsizes long saved place labels within a bounded chip', (
    tester,
  ) async {
    const label =
        'A saved destination with a label that is too long for one chip';

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: SavedPlaceQuickActions(
            places: const [SavedPlace(label: label, iconName: 'map_pin')],
            onPlaceTap: (_) {},
            onAddPlace: () {},
          ),
        ),
      ),
    );

    final labelText = tester.widget<Text>(find.text(label));
    expect(labelText.maxLines, 1);
    expect(labelText.overflow, TextOverflow.ellipsis);
    expect(
      tester.getSize(find.byType(AnimatedContainer).first).width,
      lessThan(240),
    );
  });

  testWidgets(
    'exposes semantic tap and long-press actions on saved-place and add chips',
    (tester) async {
      final semantics = tester.ensureSemantics();
      SavedPlace? tappedPlace;
      SavedPlace? longPressedPlace;
      var addTapped = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: SavedPlaceQuickActions(
              places: const [
                SavedPlace(
                  label: 'Home',
                  iconName: 'house',
                  isDefault: true,
                  latitude: 14.6,
                  longitude: 120.98,
                ),
              ],
              onPlaceTap: (place) => tappedPlace = place,
              onPlaceLongPress: (place) => longPressedPlace = place,
              onAddPlace: () => addTapped++,
            ),
          ),
        ),
      );

      final savedPlaceFinder = find.semantics.byLabel('Saved place Home');
      tester.semantics.tap(savedPlaceFinder);
      tester.semantics.longPress(savedPlaceFinder);
      tester.semantics.tap(find.semantics.byLabel('Add saved place'));
      await tester.pump();

      expect(tappedPlace?.label, 'Home');
      expect(longPressedPlace?.label, 'Home');
      expect(addTapped, 1);

      semantics.dispose();
    },
  );
}
