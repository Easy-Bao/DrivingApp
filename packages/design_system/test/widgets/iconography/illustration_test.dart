import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget host(Widget child, {bool reduceMotion = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 844),
        disableAnimations: reduceMotion,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  );

  testWidgets('draws every illustration', (tester) async {
    for (final illustration in AppIllustration.values) {
      await tester.pumpWidget(
        host(AppIllustrationPicture(illustration, key: ValueKey(illustration))),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppSvg), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('fits default illustrations inside the optical 96dp box', (
    tester,
  ) async {
    for (final illustration in AppIllustration.values) {
      await tester.pumpWidget(
        host(AppIllustrationPicture(illustration, key: ValueKey(illustration))),
      );
      await tester.pumpAndSettle();
      final svg = tester.widget<AppSvg>(find.byType(AppSvg));
      expect(svg.width, lessThanOrEqualTo(AppSize.illustrationSize));
      expect(svg.height, lessThanOrEqualTo(AppSize.illustrationSize));
    }

    await tester.pumpWidget(
      host(const AppIllustrationPicture(AppIllustration.notifications)),
    );
    await tester.pumpAndSettle();
    final bell = tester.widget<AppSvg>(find.byType(AppSvg));
    expect(bell.width, closeTo(96.0 * (350 / 356), 0.1));
    expect(bell.height, closeTo(96.0, 0.1));

    await tester.pumpWidget(
      host(const AppIllustrationPicture(AppIllustration.search)),
    );
    await tester.pumpAndSettle();
    final search = tester.widget<AppSvg>(find.byType(AppSvg));
    expect(search.width, closeTo(96.0, 0.1));
    expect(search.height, closeTo(96.0 / (678.1 / 505.2), 0.1));
  });

  testWidgets('supports compact maxSize and explicit thumbnail height', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const AppIllustrationPicture(
          AppIllustration.offline,
          maxSize: AppSize.illustrationCompactSize,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final compact = tester.widget<AppSvg>(find.byType(AppSvg));
    expect(compact.width, closeTo(80.0, 0.1));
    expect(compact.height, closeTo(80.0 / (1260.0 / 972.5), 0.1));

    await tester.pumpWidget(
      host(const AppIllustrationPicture(AppIllustration.messages, height: 36)),
    );
    await tester.pumpAndSettle();
    final thumbnail = tester.widget<AppSvg>(find.byType(AppSvg));
    expect(thumbnail.width, isNull);
    expect(thumbnail.height, 36);
  });

  test('uses only palette colors', () {
    final palette = {
      for (final color in const [
        AppPalette.white,
        AppPalette.softWhite,
        AppPalette.gray100,
        AppPalette.gray200,
        AppPalette.gray400,
        AppPalette.gray500,
        AppPalette.gray600,
        AppPalette.gray800,
        AppPalette.gray900,
        AppPalette.obsidian,
      ])
        color.toARGB32().toRadixString(16).substring(2).toUpperCase(),
      'FFF',
    };
    const suppliedArtwork = {
      'announcement.svg',
      'driver_no_response.svg',
      'driver_not_found.svg',
    };
    final hexColor = RegExp('#([0-9A-Fa-f]{3,6})');
    for (final file in Directory('assets/illustrations').listSync()) {
      if (suppliedArtwork.contains(file.uri.pathSegments.last)) continue;
      final used = {
        for (final match in hexColor.allMatches(
          (file as File).readAsStringSync(),
        ))
          match[1]!.toUpperCase(),
      };
      expect(used.difference(palette), isEmpty, reason: file.path);
    }
  });

  testWidgets('empty view prefers the illustration over the icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const AppEmptyView(
          icon: AppIcons.route,
          illustration: AppIllustration.mapRoute,
          title: 'No rides yet',
          message: 'Your rides will appear here.',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppIllustrationPicture), findsOneWidget);
    expect(find.byType(AppIconTile), findsNothing);
  });

  testWidgets('ride scene drives in once and settles', (tester) async {
    await tester.pumpWidget(host(const AppRideScene(vehicleType: 'tricycle')));
    final vehicle = find.byType(AppVehiclePicture);
    final start = tester.getTopLeft(vehicle).dx;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(vehicle).dx, lessThan(start));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ride scene stays still with reduced motion', (tester) async {
    await tester.pumpWidget(
      host(const AppRideScene(isDriving: true), reduceMotion: true),
    );
    expect(tester.hasRunningAnimations, isFalse);
    final vehicle = find.byType(AppVehiclePicture);
    final start = tester.getTopLeft(vehicle);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getTopLeft(vehicle), start);
  });
}
