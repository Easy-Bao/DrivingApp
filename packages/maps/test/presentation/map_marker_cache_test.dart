import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maps/maps.dart';

void main() {
  const color = TripMapMarkerStyle.ownLocation;
  setUp(MapMarkerCache.clear);

  Future<ui.Image> decode(Uint8List bytes) async =>
      (await (await ui.instantiateImageCodec(bytes)).getNextFrame()).image;

  testWidgets('markers of one vehicle type share a single image', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final images = await Future.wait([
        for (var marker = 0; marker < 3; marker++)
          MapMarkerCache.imageFor(color, vehicleType: 'Tricycle'),
      ]);
      expect(images, everyElement(same(images.first)));
      expect(
        await MapMarkerCache.imageFor(color, vehicleType: 'Tricycle'),
        same(images.first),
      );
      expect(await MapMarkerCache.imageFor(color), isNot(same(images.first)));
    });
  });

  testWidgets('vehicles are drawn at the pixel ratio of the screen', (
    tester,
  ) async {
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final ratio in [2.0, 3.0]) {
      tester.view.devicePixelRatio = ratio;
      await tester.runAsync(() async {
        final image = await decode(
          await MapMarkerCache.imageFor(color, vehicleType: 'Tricycle'),
        );
        expect(image.width, TripMapMarkerStyle.vehicleSize * ratio);
        image.dispose();
      });
    }
  });

  testWidgets('a marker that could not be drawn is tried again', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.allMessagesHandler = (channel, handler, message) =>
        channel == 'flutter/assets' ? null : handler?.call(message);
    addTearDown(() => messenger.allMessagesHandler = null);
    await tester.runAsync(() async {
      await expectLater(
        MapMarkerCache.imageFor(color, vehicleType: 'Bao Bao'),
        throwsA(anything),
      );
    });

    messenger.allMessagesHandler = null;
    await tester.runAsync(() async {
      expect(
        await MapMarkerCache.imageFor(color, vehicleType: 'Bao Bao'),
        isNotEmpty,
      );
    });
  });
}
