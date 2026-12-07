import 'dart:convert';

import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_photo_viewer.dart';

void main() {
  final validPng = AvatarImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    ),
    version: 1,
  );

  Widget buildHost({required String imagePath, required AvatarImage? image}) {
    return Builder(
      builder: (context) => MaterialApp(
        theme: AppTheme.main,
        onGenerateRoute: (_) => AppTransitionPage<void>.push(
          child: Scaffold(
            key: const ValueKey<String>('profile-viewer-host'),
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  key: const ValueKey<String>('open-photo-viewer'),
                  onPressed: () => showProfilePhotoViewer(
                    context,
                    imagePath: imagePath,
                    image: image,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ).createRoute(context),
      ),
    );
  }

  testWidgets(
    'displays a large centered circular photo over a translucent blurred backdrop',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHost(imagePath: '', image: validPng));
      await tester.pumpAndSettle();
      final hostFinder = find.byKey(
        const ValueKey<String>('profile-viewer-host'),
      );
      final hostRect = tester.getRect(hostFinder);
      await tester.tap(find.byKey(const ValueKey<String>('open-photo-viewer')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(tester.getRect(hostFinder), hostRect);
      await tester.pumpAndSettle();
      expect(tester.getRect(hostFinder), hostRect);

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
      expect(tester.getRect(backdropFinder), hostRect);
      expect(circleRect.width, closeTo(350, 0.5));
      expect(circleRect.height, closeTo(350, 0.5));
      expect(circleRect.center.dx, closeTo(viewerRect.center.dx, 0.5));
      expect(circleRect.center.dy, closeTo(viewerRect.center.dy, 0.5));

      final frame = tester.widget<DecoratedBox>(
        find.descendant(of: circleFinder, matching: find.byType(DecoratedBox)),
      );
      final decoration = frame.decoration as BoxDecoration;
      expect(frame.position, DecorationPosition.foreground);
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.border, isNotNull);
      expect(decoration.boxShadow, isNull);

      final image = tester.widget<Image>(
        find.descendant(of: circleFinder, matching: find.byType(Image)),
      );
      expect(image.fit, BoxFit.cover);
      expect(tester.getSize(find.byType(Image)).width, greaterThan(340));

      await tester.tapAt(circleRect.center);
      await tester.pumpAndSettle();
      expect(viewerFinder, findsOneWidget);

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
          home: const ProfilePhotoViewer(imagePath: '', image: null),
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
