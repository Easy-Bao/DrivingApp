import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';
import 'package:passenger/src/features/saved_places/presentation/pages/add_saved_place_page.dart';

void main() {
  testWidgets(
    'validates name inline, allows icon selection without OS splash, and pops SavedPlace',
    (tester) async {
      SavedPlace? savedPlace;
      const place = Place(
        id: 'place-1',
        name: 'Coffee Lab',
        fullAddress: '123 Bonifacio High St, Taguig',
        latitude: 14.5505,
        longitude: 121.0509,
      );

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    savedPlace = await context.push<SavedPlace>('/add');
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/add',
            builder: (context, state) => AddCategoryPage(
              initialPlace: place,
              mapPreviewBuilder: (_) =>
                  const ColoredBox(color: Colors.transparent),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('123 Bonifacio High St, Taguig'), findsOneWidget);

      final nameField = find.byKey(
        const ValueKey<String>('add-place-name-field'),
      );
      await tester.enterText(nameField, '   ');
      await tester.tap(find.byKey(const ValueKey<String>('add-place-save')));
      await tester.pump();
      expect(find.text('Enter a name for this place.'), findsOneWidget);

      await tester.enterText(nameField, 'Favorite Cafe');
      await tester.pump();
      expect(find.text('Enter a name for this place.'), findsNothing);

      final starOption = find.byKey(
        const ValueKey<String>('add-place-icon-star'),
      );
      final starInkWell = tester.widget<InkWell>(starOption);
      expect(starInkWell.enableFeedback, isFalse);
      expect(starInkWell.splashFactory, NoSplash.splashFactory);

      await tester.ensureVisible(starOption);
      await tester.tap(starOption);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('add-place-save')));
      await tester.pumpAndSettle();

      expect(savedPlace, isNotNull);
      expect(savedPlace!.label, 'Favorite Cafe');
      expect(savedPlace!.iconName, 'star');
      expect(savedPlace!.savedAddress, '123 Bonifacio High St, Taguig');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('displays Edit place title when editing an existing place', (
    tester,
  ) async {
    const place = Place(
      id: 'place-1',
      name: 'Home',
      fullAddress: '123 Main St',
      latitude: 14.5505,
      longitude: 121.0509,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AddCategoryPage(
          initialPlace: place,
          initialLabel: 'Home',
          initialIconName: 'house',
          isEditing: true,
          mapPreviewBuilder: (_) => const ColoredBox(color: Colors.transparent),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit place'), findsOneWidget);
    expect(find.text('Add place'), findsNothing);
  });

  testWidgets('rejects a name another place already uses', (tester) async {
    const place = Place(
      id: 'place-1',
      name: 'Gym',
      fullAddress: '5 Gym Rd',
      latitude: 14.5,
      longitude: 121.0,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AddCategoryPage(
          initialPlace: place,
          takenLabels: const ['Home', 'Gym'],
          mapPreviewBuilder: (_) => const ColoredBox(color: Colors.transparent),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final nameField = find.byKey(
      const ValueKey<String>('add-place-name-field'),
    );
    await tester.enterText(nameField, ' gym ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(
      find.text('You already have a place with this name.'),
      findsOneWidget,
    );
  });

  testWidgets('moves the pin without leaving the page', (tester) async {
    const place = Place(
      id: 'place-1',
      name: 'Gym',
      fullAddress: '5 Gym Rd',
      latitude: 14.5,
      longitude: 121.0,
    );
    const moved = Place(
      id: 'place-2',
      name: 'Gym annex',
      fullAddress: '7 Gym Rd',
      latitude: 14.6,
      longitude: 121.1,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AddCategoryPage(
          initialPlace: place,
          mapPreviewBuilder: (_) => const ColoredBox(color: Colors.transparent),
          pickLocation: (_) async => moved,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Adjust pin'));
    await tester.pumpAndSettle();

    expect(find.text('7 Gym Rd'), findsOneWidget);
  });

  testWidgets(
    'quick label suggestions exclude taken names, apply label and matching icon, and support clearing',
    (tester) async {
      SavedPlace? savedPlace;
      const place = Place(
        id: 'place-1',
        name: 'Purok 4, Rizal Avenue',
        fullAddress: 'Purok 4, Rizal Avenue, Pagadian City',
        latitude: 7.828,
        longitude: 123.434,
      );

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    savedPlace = await context.push<SavedPlace>('/add');
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/add',
            builder: (context, state) => AddCategoryPage(
              initialPlace: place,
              takenLabels: const ['Home'],
              mapPreviewBuilder: (_) =>
                  const ColoredBox(color: Colors.transparent),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('add-place-preset-home')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('add-place-preset-gym')),
        findsOneWidget,
      );

      final clearName = find.byKey(
        const ValueKey<String>('add-place-clear-name'),
      );
      await tester.ensureVisible(clearName);
      await tester.tap(clearName);
      await tester.pump();
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('add-place-name-field')),
            )
            .controller
            ?.text,
        isEmpty,
      );

      final gymPreset = find.byKey(
        const ValueKey<String>('add-place-preset-gym'),
      );
      await tester.ensureVisible(gymPreset);
      await tester.tap(gymPreset);
      await tester.pumpAndSettle();

      final previewTitle = tester.widget<Text>(
        find.byKey(const ValueKey<String>('add-place-preview-title')),
      );
      expect(previewTitle.data, 'Gym');

      await tester.tap(find.byKey(const ValueKey<String>('add-place-save')));
      await tester.pumpAndSettle();

      expect(savedPlace, isNotNull);
      expect(savedPlace!.label, 'Gym');
      expect(savedPlace!.iconName, 'dumbbell');
    },
  );

  testWidgets(
    'fits narrow large-text viewports cleanly without overflow and shows bottom primary Save CTA',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const place = Place(
        id: 'place-1',
        name: 'Coffee Lab',
        fullAddress: '123 Bonifacio High St, Taguig',
        latitude: 14.5505,
        longitude: 121.0509,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.8)),
            child: child!,
          ),
          home: AddCategoryPage(
            initialPlace: place,
            mapPreviewBuilder: (_) =>
                const ColoredBox(color: Colors.transparent),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add place'), findsOneWidget);
      expect(find.text('Save place'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('add-place-save')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('quick-label preset chips expose semantic tap activation', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    const place = Place(
      id: 'place-1',
      name: 'Coffee Lab',
      fullAddress: '123 Bonifacio High St, Taguig',
      latitude: 14.5505,
      longitude: 121.0509,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AddCategoryPage(
          initialPlace: place,
          mapPreviewBuilder: (_) => const ColoredBox(color: Colors.transparent),
        ),
      ),
    );
    await tester.pumpAndSettle();

    tester.semantics.tap(find.semantics.byLabel('Work'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(
      find.byKey(const ValueKey<String>('add-place-name-field')),
    );
    expect(field.controller?.text, 'Work');

    semantics.dispose();
  });
}
