import 'package:design_system/design_system.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('draws the picture of each vehicle type', (tester) async {
    for (final (type, asset) in const [
      ('Bao Bao', 'bao_bao'),
      ('bao-bao', 'bao_bao'),
      ('TRICYCLE', 'tricycle'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(home: Center(child: AppVehiclePicture.of(type))),
      );
      await tester.pumpAndSettle();
      final loader = tester
          .widget<SvgPicture>(find.byType(SvgPicture))
          .bytesLoader;
      expect(
        (loader as SvgAssetLoader).assetName,
        'assets/vehicles/$asset.svg',
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('greys out the vehicle of a cancelled trip', (tester) async {
    for (final (type, asset) in const [
      ('Bao Bao', 'bao_bao_cancelled'),
      ('Tricycle', 'tricycle_cancelled'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(home: Center(child: AppVehiclePicture.cancelled(type))),
      );
      await tester.pumpAndSettle();
      final loader = tester
          .widget<SvgPicture>(find.byType(SvgPicture))
          .bytesLoader;
      expect(
        (loader as SvgAssetLoader).assetName,
        'assets/vehicles/$asset.svg',
      );
      expect(tester.getSize(find.byType(SvgPicture)), const Size.square(40));
      expect(tester.takeException(), isNull);
    }
    expect(AppVehiclePicture.cancelled('Sedan'), isNull);
  });

  testWidgets('has a square map marker for each vehicle type', (tester) async {
    for (final type in ['Bao Bao', 'Tricycle']) {
      final marker = await tester.runAsync(
        () => AppVehiclePicture.loadMapMarker(type),
      );
      addTearDown(marker!.picture.dispose);
      expect(marker.size, const Size.square(120));
    }
    expect(await AppVehiclePicture.loadMapMarker('Sedan'), isNull);
  });

  test('has no picture for an unknown vehicle', () {
    for (final type in [null, '', 'Sedan']) {
      expect(AppVehiclePicture.of(type), isNull);
    }
  });
}
