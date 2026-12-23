import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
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
