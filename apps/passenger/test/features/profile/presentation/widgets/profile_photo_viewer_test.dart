import 'dart:convert';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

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

  Widget buildHost({
    required String imagePath,
    required AvatarImage? image,
    Rect? sourceRect,
    Rect? Function()? resolveSourceRect,
    int? previewCacheWidth,
    bool disableAnimations = false,
    List<DisplayFeature> displayFeatures = const <DisplayFeature>[],
  }) {
    return Builder(
      builder: (context) => MaterialApp(
        theme: AppTheme.main,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: disableAnimations,
            displayFeatures: displayFeatures,
          ),
          child: child!,
        ),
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
                    sourceRect: sourceRect,
                    resolveSourceRect: resolveSourceRect,
                    previewCacheWidth: previewCacheWidth,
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

      final closeButton = tester.widget<IconButton>(
        find.byKey(const ValueKey<String>('passenger-photo-viewer-close')),
      );
      expect(
        closeButton.style?.backgroundColor?.resolve(<WidgetState>{}),
        Colors.transparent,
      );
      expect(
        closeButton.style?.surfaceTintColor?.resolve(<WidgetState>{}),
        Colors.transparent,
      );

      await tester.tapAt(circleRect.center);
      await tester.pumpAndSettle();
      expect(viewerFinder, findsOneWidget);

      await tester.tapAt(Offset(viewerRect.center.dx, viewerRect.bottom - 24));
      await tester.pumpAndSettle();
      expect(viewerFinder, findsNothing);
    },
  );

  testWidgets(
    'shades the top bar for contrast without blocking backdrop taps',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildHost(imagePath: '', image: validPng));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('open-photo-viewer')));
      await tester.pumpAndSettle();

      final scrimFinder = find.byKey(
        const ValueKey<String>('passenger-photo-viewer-chrome-scrim'),
      );
      final gradient =
          (tester.widget<DecoratedBox>(scrimFinder).decoration as BoxDecoration)
                  .gradient!
              as LinearGradient;
      expect(gradient.colors.first.a, greaterThanOrEqualTo(0.55));
      expect(gradient.colors.last.a, 0);
      expect(
        find.ancestor(of: scrimFinder, matching: find.byType(IgnorePointer)),
        findsWidgets,
      );

      final closeRect = tester.getRect(
        find.byKey(const ValueKey<String>('passenger-photo-viewer-close')),
      );
      final scrimRect = tester.getRect(scrimFinder);
      expect(scrimRect.bottom, greaterThan(closeRect.bottom));

      await tester.tapAt(
        Offset(closeRect.center.dx + 120, closeRect.bottom + 16),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('passenger-photo-viewer')),
        findsNothing,
      );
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

  testWidgets(
    'flies smoothly from sourceRect to center and back on dismiss without shifting the host',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      const sourceRect = Rect.fromLTWH(147, 112, 96, 96);
      await tester.pumpWidget(
        buildHost(imagePath: '', image: validPng, sourceRect: sourceRect),
      );
      await tester.pumpAndSettle();

      final hostFinder = find.byKey(
        const ValueKey<String>('profile-viewer-host'),
      );
      final hostRect = tester.getRect(hostFinder);

      await tester.tap(find.byKey(const ValueKey<String>('open-photo-viewer')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(tester.getRect(hostFinder), hostRect);

      final viewerRect = tester.getRect(
        find.byKey(const ValueKey<String>('passenger-photo-viewer')),
      );
      final circleFinder = find.byKey(
        const ValueKey<String>('passenger-photo-viewer-circle'),
      );
      final openingRect = tester.getRect(circleFinder);
      expect(openingRect.width, greaterThan(sourceRect.width));
      expect(openingRect.width, lessThan(350));
      expect(openingRect.center.dy, greaterThan(sourceRect.center.dy));
      expect(openingRect.center.dy, lessThan(viewerRect.center.dy));

      await tester.pumpAndSettle();
      final settledRect = tester.getRect(circleFinder);
      expect(settledRect.width, closeTo(350, 0.5));
      expect(settledRect.center.dy, closeTo(viewerRect.center.dy, 0.5));

      await tester.tap(
        find.byKey(const ValueKey<String>('passenger-photo-viewer-close')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      final closingRect = tester.getRect(circleFinder);
      expect(closingRect.width, lessThan(settledRect.width));
      expect(closingRect.center.dy, lessThan(settledRect.center.dy));

      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('passenger-photo-viewer')),
        findsNothing,
      );
    },
  );

  testWidgets('eases a pinch zoom back to rest during the return flight', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const sourceRect = Rect.fromLTWH(147, 112, 96, 96);
    await tester.pumpWidget(
      buildHost(imagePath: '', image: validPng, sourceRect: sourceRect),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('open-photo-viewer')));
    await tester.pumpAndSettle();

    final controller = tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    controller.value = Matrix4.diagonal3Values(3, 3, 1);
    await tester.pump();

    final circleFinder = find.byKey(
      const ValueKey<String>('passenger-photo-viewer-circle'),
    );
    expect(tester.getRect(circleFinder).width, closeTo(1050, 0.5));

    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-photo-viewer-close')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    final closingScale = controller.value.getMaxScaleOnAxis();
    expect(closingScale, lessThan(3));
    expect(tester.getRect(circleFinder).width, lessThan(350));

    await tester.pump(const Duration(milliseconds: 60));
    expect(controller.value.getMaxScaleOnAxis(), closeTo(1, 0.001));
    expect(
      find.byKey(const ValueKey<String>('passenger-photo-viewer')),
      findsOneWidget,
    );

    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('passenger-photo-viewer')),
      findsNothing,
    );
  });

  testWidgets(
    'shows the cached avatar until the full photo decodes, then swaps it',
    (tester) async {
      imageCache
        ..clear()
        ..clearLiveImages();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        buildHost(
          imagePath: '',
          image: validPng,
          sourceRect: const Rect.fromLTWH(147, 112, 96, 96),
          previewCacheWidth: 96,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('open-photo-viewer')));
      await tester.pump();

      final previewFinder = find.descendant(
        of: find.byKey(const ValueKey<String>('passenger-photo-viewer-circle')),
        matching: find.byKey(
          const ValueKey<String>('passenger-photo-viewer-preview'),
        ),
      );
      expect(previewFinder, findsOneWidget);
      final preview = tester.widget<Image>(previewFinder);
      expect(preview.image, isA<ResizeImage>());
      expect((preview.image as ResizeImage).width, 96);

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
      expect(previewFinder, findsNothing);
    },
  );

  testWidgets(
    'starts the flight in the avatar ring and settles on the viewer border',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      const sourceRect = Rect.fromLTWH(147, 112, 96, 96);
      await tester.pumpWidget(
        buildHost(imagePath: '', image: validPng, sourceRect: sourceRect),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('open-photo-viewer')));
      await tester.pump();

      final circleFinder = find.byKey(
        const ValueKey<String>('passenger-photo-viewer-circle'),
      );
      double borderAlpha() {
        final decoration =
            tester
                    .widget<DecoratedBox>(
                      find.descendant(
                        of: circleFinder,
                        matching: find.byType(DecoratedBox),
                      ),
                    )
                    .decoration
                as BoxDecoration;
        return (decoration.border! as Border).top.color.a;
      }

      double photoInset() =>
          (tester
                      .widget<Padding>(
                        find
                            .descendant(
                              of: circleFinder,
                              matching: find.byType(Padding),
                            )
                            .first,
                      )
                      .padding
                  as EdgeInsets)
              .left;

      expect(borderAlpha(), closeTo(0, 0.01));
      expect(photoInset(), closeTo(4 * 350 / 96, 0.5));

      await tester.pumpAndSettle();
      expect(borderAlpha(), closeTo(0.7, 0.01));
      expect(photoInset(), closeTo(0, 0.01));
    },
  );

  testWidgets('returns to where the avatar is when the viewer closes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var avatarRect = const Rect.fromLTWH(147, 112, 96, 96);
    await tester.pumpWidget(
      buildHost(
        imagePath: '',
        image: validPng,
        resolveSourceRect: () => avatarRect,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('open-photo-viewer')));
    await tester.pumpAndSettle();

    final viewerRect = tester.getRect(
      find.byKey(const ValueKey<String>('passenger-photo-viewer')),
    );
    avatarRect = const Rect.fromLTWH(147, 640, 96, 96);

    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-photo-viewer-close')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    final closingRect = tester.getRect(
      find.byKey(const ValueKey<String>('passenger-photo-viewer-circle')),
    );
    expect(closingRect.center.dy, greaterThan(viewerRect.center.dy));

    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('passenger-photo-viewer')),
      findsNothing,
    );
  });

  testWidgets('announces the profile picture title once', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(buildHost(imagePath: '', image: validPng));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('open-photo-viewer')));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Profile picture'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Photo')),
      isSemantics(label: 'Photo', hint: 'Pinch to zoom', isImage: true),
    );
    semantics.dispose();
  });

  testWidgets('skips spatial flight under reduced motion', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const sourceRect = Rect.fromLTWH(147, 112, 96, 96);
    await tester.pumpWidget(
      buildHost(
        imagePath: '',
        image: validPng,
        sourceRect: sourceRect,
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('open-photo-viewer')));
    await tester.pump();

    final viewerRect = tester.getRect(
      find.byKey(const ValueKey<String>('passenger-photo-viewer')),
    );
    final circleRect = tester.getRect(
      find.byKey(const ValueKey<String>('passenger-photo-viewer-circle')),
    );
    expect(circleRect.width, closeTo(350, 0.5));
    expect(circleRect.center.dy, closeTo(viewerRect.center.dy, 0.5));
  });

  testWidgets(
    'scopes route semantics and stays within the anchored sub-screen on hinge displays',
    (tester) async {
      tester.view.physicalSize = const Size(800, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      const hinge = DisplayFeature(
        bounds: Rect.fromLTWH(390, 0, 20, 844),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureFlat,
      );
      const sourceRect = Rect.fromLTWH(557, 112, 96, 96);

      await tester.pumpWidget(
        buildHost(
          imagePath: '',
          image: validPng,
          sourceRect: sourceRect,
          displayFeatures: const <DisplayFeature>[hinge],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('open-photo-viewer')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      final viewerFinder = find.byKey(
        const ValueKey<String>('passenger-photo-viewer'),
      );
      final routeSemantics = tester
          .widgetList<Semantics>(
            find.ancestor(of: viewerFinder, matching: find.byType(Semantics)),
          )
          .where(
            (widget) =>
                widget.properties.scopesRoute == true &&
                widget.explicitChildNodes,
          );
      expect(routeSemantics, isNotEmpty);

      final viewerRect = tester.getRect(viewerFinder);
      expect(viewerRect.left, closeTo(410, 0.5));
      expect(viewerRect.width, closeTo(390, 0.5));

      final circleFinder = find.byKey(
        const ValueKey<String>('passenger-photo-viewer-circle'),
      );
      final openingRect = tester.getRect(circleFinder);
      expect(openingRect.left, greaterThanOrEqualTo(viewerRect.left));
      expect(openingRect.right, lessThanOrEqualTo(viewerRect.right));
      expect(openingRect.center.dx, closeTo(viewerRect.center.dx, 1.0));
      expect(openingRect.center.dy, greaterThan(sourceRect.center.dy));
      expect(openingRect.center.dy, lessThan(viewerRect.center.dy));

      await tester.pumpAndSettle();
      final settledRect = tester.getRect(circleFinder);
      expect(settledRect.center.dx, closeTo(viewerRect.center.dx, 0.5));
      expect(settledRect.center.dy, closeTo(viewerRect.center.dy, 0.5));
    },
  );
}
