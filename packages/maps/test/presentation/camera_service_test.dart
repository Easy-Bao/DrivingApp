import 'package:flutter_test/flutter_test.dart';
import 'package:maps/src/presentation/camera_service.dart';

void main() {
  const manila = LatLng(14.5995, 120.9842);

  group('MapCameraService.shouldFly', () {
    test('glides for a nearby move at street zoom', () {
      expect(
        MapCameraService.shouldFly(
          from: manila,
          fromZoom: 15,
          to: const LatLng(14.6010, 120.9860),
          toZoom: 15,
        ),
        isFalse,
      );
    });

    test('flies when the target is several viewports away', () {
      expect(
        MapCameraService.shouldFly(
          from: manila,
          fromZoom: 15,
          to: const LatLng(14.6760, 121.0437),
          toZoom: 15,
        ),
        isTrue,
      );
    });

    test('glides across a city when zoomed out to city scale', () {
      expect(
        MapCameraService.shouldFly(
          from: manila,
          fromZoom: 11,
          to: const LatLng(14.6760, 121.0437),
          toZoom: 11,
        ),
        isFalse,
      );
    });

    test('flies on a large zoom change in place', () {
      expect(
        MapCameraService.shouldFly(
          from: manila,
          fromZoom: 10,
          to: manila,
          toZoom: 16,
        ),
        isTrue,
      );
    });

    test('ignores zoom when the target keeps the current zoom', () {
      expect(
        MapCameraService.shouldFly(from: manila, fromZoom: 15, to: manila),
        isFalse,
      );
    });
  });
}
