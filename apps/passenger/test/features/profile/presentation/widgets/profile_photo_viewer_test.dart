import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_photo_viewer.dart';

void main() {
  const validPngBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

  Widget buildHost({required String imagePath, required String imageData}) {
    return MaterialApp(
      theme: AppTheme.main,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              key: const ValueKey<String>('open-photo-viewer'),
              onPressed: () => showProfilePhotoViewer(
                context,
                imagePath: imagePath,
                imageData: imageData,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'displays a large centered circular photo over a translucent blurred backdrop',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        buildHost(imagePath: '', imageData: validPngBase64),
      );
      await tester.tap(find.byKey(const ValueKey<String>('open-photo-viewer')));
      await tester.pumpAndSettle();

      final viewerFinder = find.byKey(
        const ValueKey<String>('passenger-photo-viewer'),
      );
      final circleFinder = find.byKey(
        const ValueKey<String>('passenger-photo-viewer-circle'),
      );
      final backdropFinder = find.byKey(
        const ValueKey<String>('passenger-photo-viewer-backdrop'),
      );

      expect(viewerFinder, findsOneWidget);
      expect(circleFinder, findsOneWidget);
      expect(backdropFinder, findsOneWidget);
      expect(
        find.descendant(
          of: backdropFinder,
          matching: find.byType(BackdropFilter),
        ),
        findsOneWidget,
      );

      final scrim = tester.widget<ColoredBox>(
        find.descendant(of: backdropFinder, matching: find.byType(ColoredBox)),
      );
      expect(scrim.color.a, greaterThan(0));
      expect(scrim.color.a, lessThan(0.7));

      final viewerRect = tester.getRect(viewerFinder);
      final circleRect = tester.getRect(circleFinder);
      expect(circleRect.width, closeTo(350, 0.5));
      expect(circleRect.height, closeTo(350, 0.5));
      expect(circleRect.center.dx, closeTo(viewerRect.center.dx, 0.5));
      expect(circleRect.center.dy, closeTo(viewerRect.center.dy, 0.5));

      final image = tester.widget<Image>(
        find.descendant(of: circleFinder, matching: find.byType(Image)),
      );
      expect(image.fit, BoxFit.cover);
      expect(tester.getSize(find.byType(Image)).width, greaterThan(340));

      // Tapping on the circular photo itself keeps the viewer open.
      await tester.tapAt(circleRect.center);
      await tester.pumpAndSettle();
      expect(viewerFinder, findsOneWidget);

      // Tapping outside on the blurred backdrop dismisses the viewer.
      await tester.tapAt(Offset(viewerRect.center.dx, viewerRect.bottom - 24));
      await tester.pumpAndSettle();
      expect(viewerFinder, findsNothing);
    },
  );

  testWidgets(
    'renders unavailable fallback centered inside the circular frame',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: const ProfilePhotoViewer(imagePath: '', imageData: ''),
        ),
      );

      final circleFinder = find.byKey(
        const ValueKey<String>('passenger-photo-viewer-circle'),
      );
      expect(circleFinder, findsOneWidget);
      expect(
        find.descendant(
          of: circleFinder,
          matching: find.text('Profile picture unavailable'),
        ),
        findsOneWidget,
      );
    },
  );
}
