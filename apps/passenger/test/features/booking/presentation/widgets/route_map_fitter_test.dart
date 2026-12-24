import 'package:flutter_test/flutter_test.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/route_map_fitter.dart';

final class _Controller extends Fake implements AppMapController {
  @override
  bool isReleased = false;
}

void main() {
  const safeArea = EdgeInsets.only(top: 24, bottom: 16);

  group('routeMapInsets', () {
    test('leaves the panel, the back button and the pins free', () {
      final insets = routeMapInsets(
        screen: const Size(412, 917),
        safeArea: safeArea,
        panelHeight: 567,
      );
      expect(insets, const EdgeInsets.fromLTRB(48, 128, 48, 591));
    });

    test('goes beside the back button when the panel is tall', () {
      final insets = routeMapInsets(
        screen: const Size(360, 640),
        safeArea: safeArea,
        panelHeight: 440,
      );
      expect(insets, const EdgeInsets.fromLTRB(84, 64, 48, 464));
      expect(640 - insets.vertical, greaterThan(100));
    });

    test('always keeps some room, even behind a panel that fills the page', () {
      final insets = routeMapInsets(
        screen: const Size(360, 640),
        safeArea: safeArea,
        panelHeight: 620,
      );
      expect(640 - insets.vertical, 48);
    });
  });

  group('RouteMapFitter', () {
    const short = [LatLng(7.82, 123.43), LatLng(7.83, 123.44)];
    const long = [...short, LatLng(7.85, 123.46)];
    late EdgeInsets? insets;
    late List<(List<LatLng>, EdgeInsets)> fits;
    late RouteMapFitter fitter;

    setUp(() {
      insets = const EdgeInsets.only(bottom: 300);
      fits = [];
      fitter = RouteMapFitter(
        resolveInsets: () => insets,
        fit: (_, points, insets) async => fits.add((points, insets)),
      );
    });
    tearDown(() => fitter.dispose());

    test('shows the pins first and then the whole route', () {
      fitter
        ..attach(_Controller())
        ..showRoute(short)
        ..showRoute([...short])
        ..showRoute(long);
      expect(fits, [(short, insets), (long, insets)]);
    });

    testWidgets('fits once more after the panel stops changing', (
      tester,
    ) async {
      fitter
        ..attach(_Controller())
        ..showRoute(short);
      for (final height in [320.0, 360.0, 400.0]) {
        insets = EdgeInsets.only(bottom: height);
        fitter.onPanelResized();
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(fits, hasLength(1));
      await tester.pump(RouteMapFitter.settleDelay);
      expect(fits.last, (short, const EdgeInsets.only(bottom: 400)));
      expect(fits, hasLength(2));
    });

    testWidgets('leaves the map alone once the passenger moved it', (
      tester,
    ) async {
      fitter
        ..attach(_Controller())
        ..showRoute(short)
        ..onUserGesture()
        ..showRoute(long);
      insets = const EdgeInsets.only(bottom: 500);
      fitter.onPanelResized();
      await tester.pump(RouteMapFitter.settleDelay);
      expect(fits, hasLength(1));
    });

    test('shows the route again when the page gets the map back', () {
      final first = _Controller();
      fitter
        ..attach(first)
        ..showRoute(long)
        ..onUserGesture();
      first.isReleased = true;
      fitter.attach(_Controller());
      expect(fits, hasLength(2));
    });

    test('waits while the free part of the map is unknown', () {
      insets = null;
      fitter
        ..attach(_Controller())
        ..showRoute(short);
      expect(fits, isEmpty);
    });
  });

  testWidgets('measures the panel and skips while typing', (tester) async {
    final panelKey = GlobalKey();
    var resizes = 0;
    late BuildContext page;
    Future<void> pump(double height, {double keyboard = 0}) =>
        tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: const Size(412, 917),
              padding: safeArea,
              viewInsets: EdgeInsets.only(bottom: keyboard),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Builder(
                builder: (context) {
                  page = context;
                  return Align(
                    alignment: Alignment.bottomCenter,
                    child: RouteMapPanel(
                      key: panelKey,
                      onResized: () => resizes++,
                      child: SizedBox(height: height),
                    ),
                  );
                },
              ),
            ),
          ),
        );

    await pump(300);
    expect(routeMapInsetsOf(page, panelKey)?.bottom, 324);
    expect(resizes, 0);
    await pump(420);
    expect(routeMapInsetsOf(page, panelKey)?.bottom, 444);
    expect(resizes, 1);
    await pump(420, keyboard: 280);
    expect(routeMapInsetsOf(page, panelKey), isNull);
  });
}
