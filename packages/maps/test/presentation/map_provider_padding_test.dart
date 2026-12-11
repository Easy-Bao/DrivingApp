import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show MapWidget;
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  MapboxMapsFlutterPlatform? previousPlatform;

  setUp(() {
    try {
      previousPlatform = MapboxMapsFlutterPlatform.instance;
    } on AssertionError {
      previousPlatform = null;
    }
  });

  tearDown(() {
    if (previousPlatform case final platform?) {
      MapboxMapsFlutterPlatform.instance = platform;
    }
  });

  testWidgets('loading rebuild does not request a new camera transition', (
    tester,
  ) async {
    final platform = _TestMapPlatform();
    MapboxMapsFlutterPlatform.instance = platform;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MapProvider.buildMapView(latitude: 14.5, longitude: 120.9),
        ),
      ),
    );
    final initial = platform.viewport;
    platform.onMapEvent!(_loadedEvent());
    await tester.pump();
    expect(platform.viewport, equals(initial));
  });

  testWidgets('covers the native map until its first loaded event', (
    tester,
  ) async {
    final platform = _TestMapPlatform();
    MapboxMapsFlutterPlatform.instance = platform;
    var loadedCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MapProvider.buildMapView(
            latitude: 14.5,
            longitude: 120.9,
            onMapLoaded: () => loadedCalls++,
          ),
        ),
      ),
    );
    expect(find.text('Loading map…'), findsOneWidget);
    expect(loadedCalls, 0);
    expect(find.byType(MapWidget), findsOneWidget);
    platform.onMapEvent!(_loadedEvent());
    await tester.pump();
    expect(find.text('Loading map…'), findsNothing);
    expect(loadedCalls, 1);
    platform.onMapEvent!(_loadedEvent());
    expect(loadedCalls, 1);
    expect(find.byType(MapWidget), findsOneWidget);
    platform.onMapEvent!(
      MapLoadingErrorEventData(
        type: MapLoadErrorType.TILE,
        message: 'Later tile failure',
        timestamp: 0,
      ),
    );
    await tester.pump();
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('offers retry on initial failure and ignores old map events', (
    tester,
  ) async {
    final platform = _TestMapPlatform();
    MapboxMapsFlutterPlatform.instance = platform;
    var loadedCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MapProvider.buildMapView(
            latitude: 14.5,
            longitude: 120.9,
            onMapLoaded: () => loadedCalls++,
          ),
        ),
      ),
    );
    final oldMapEvent = platform.onMapEvent!;
    final oldKey = tester.widget<MapWidget>(find.byType(MapWidget)).key;
    oldMapEvent(
      MapLoadingErrorEventData(
        type: MapLoadErrorType.STYLE,
        message: 'Network unavailable',
        timestamp: 0,
      ),
    );
    await tester.pump();
    expect(find.text('Retry'), findsOneWidget);
    expect(
      find.text('The map couldn’t load. Please try again.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(tester.widget<MapWidget>(find.byType(MapWidget)).key, isNot(oldKey));
    expect(find.text('Loading map…'), findsOneWidget);
    oldMapEvent(_loadedEvent());
    await tester.pump();
    expect(loadedCalls, 0);
    expect(find.text('Loading map…'), findsOneWidget);
    platform.onMapEvent!(_loadedEvent());
    await tester.pump();
    expect(find.text('Loading map…'), findsNothing);
  });

  testWidgets('shows the first styled frame before all tiles finish loading', (
    tester,
  ) async {
    final platform = _TestMapPlatform();
    MapboxMapsFlutterPlatform.instance = platform;
    var loadedCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MapProvider.buildMapView(
            latitude: 14.5,
            longitude: 120.9,
            onMapLoaded: () => loadedCalls++,
          ),
        ),
      ),
    );

    final interval = _loadedEvent().timeInterval;
    final frame = RenderFrameFinishedEventData(
      timeInterval: interval,
      renderMode: RenderMode.PARTIAL,
      needsRepaint: true,
      placementChanged: false,
    );
    platform.onMapEvent!(frame);
    await tester.pump();
    expect(find.text('Loading map…'), findsOneWidget);

    platform.onMapEvent!(StyleLoadedEventData(timeInterval: interval));
    await tester.pump();
    expect(find.text('Loading map…'), findsOneWidget);

    platform.onMapEvent!(frame);
    await tester.pump();
    expect(find.text('Loading map…'), findsNothing);
    expect(loadedCalls, 0);

    platform.onMapEvent!(
      MapLoadingErrorEventData(
        type: MapLoadErrorType.TILE,
        message: 'One tile is unavailable',
        timestamp: 0,
      ),
    );
    await tester.pump();
    expect(find.text('Retry'), findsNothing);

    platform.onMapEvent!(_loadedEvent());
    await tester.pump();
    expect(loadedCalls, 1);
  });

  testWidgets('buildMapView preserves and forwards camera padding', (
    tester,
  ) async {
    const testPadding = EdgeInsets.fromLTRB(10, 20, 30, 40);
    final platform = _TestMapPlatform();
    MapboxMapsFlutterPlatform.instance = platform;

    final mapView = MapProvider.buildMapView(
      latitude: 14.5995,
      longitude: 120.9842,
      padding: testPadding,
    );

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: mapView)));

    final viewport = platform.viewport! as CameraViewportState;
    expect(viewport.padding, testPadding);
    expect(viewport.center!.coordinates.lat, 14.5995);
    expect(viewport.center!.coordinates.lng, 120.9842);
    expect(viewport.zoom, 14.0);
  });

  testWidgets(
    'hides logo, attribution, scale bar, and compass on map creation and keeps cover until applied',
    (tester) async {
      final platform = _TestMapPlatform();
      final chromeCompleter = Completer<void>();
      final mapInterface = _FakeMapInterface(
        onUpdateOrnament: () => chromeCompleter.future,
      );
      MapboxMapsFlutterPlatform.instance = platform;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MapProvider.buildMapView(latitude: 14.5, longitude: 120.9),
          ),
        ),
      );

      platform.onMapCreated!(mapInterface);
      await tester.pump();

      expect(mapInterface.logoSettings.updates, hasLength(1));
      expect(mapInterface.logoSettings.updates.single.enabled, isFalse);
      expect(mapInterface.attributionSettings.updates, hasLength(1));
      expect(mapInterface.attributionSettings.updates.single.enabled, isFalse);
      expect(mapInterface.scaleBarSettings.updates, hasLength(1));
      expect(mapInterface.scaleBarSettings.updates.single.enabled, isFalse);
      expect(mapInterface.compassSettings.updates, hasLength(1));
      expect(mapInterface.compassSettings.updates.single.enabled, isFalse);

      final interval = _loadedEvent().timeInterval;
      platform.onMapEvent!(StyleLoadedEventData(timeInterval: interval));
      platform.onMapEvent!(
        RenderFrameFinishedEventData(
          timeInterval: interval,
          renderMode: RenderMode.PARTIAL,
          needsRepaint: true,
          placementChanged: false,
        ),
      );
      await tester.pump();
      expect(find.text('Loading map…'), findsOneWidget);

      chromeCompleter.complete();
      await tester.pump();
      expect(find.text('Loading map…'), findsNothing);

      platform.onMapEvent!(_loadedEvent());
      await tester.pump();
      expect(mapInterface.logoSettings.updates, hasLength(1));
      expect(mapInterface.attributionSettings.updates, hasLength(1));
      expect(mapInterface.scaleBarSettings.updates, hasLength(1));
      expect(mapInterface.compassSettings.updates, hasLength(1));
    },
  );

  testWidgets(
    'retries hiding ornaments on map loaded when the initial creation attempt fails',
    (tester) async {
      final platform = _TestMapPlatform();
      var failFirstBatch = true;
      final mapInterface = _FakeMapInterface(
        onUpdateOrnament: () async {
          if (failFirstBatch) {
            throw StateError('transient channel failure');
          }
        },
      );
      MapboxMapsFlutterPlatform.instance = platform;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MapProvider.buildMapView(latitude: 14.5, longitude: 120.9),
          ),
        ),
      );

      platform.onMapCreated!(mapInterface);
      await tester.pump();
      expect(find.text('Loading map…'), findsOneWidget);

      failFirstBatch = false;
      platform.onMapEvent!(_loadedEvent());
      await tester.pump();

      expect(find.text('Loading map…'), findsNothing);
      expect(mapInterface.logoSettings.updates, hasLength(2));
      expect(mapInterface.attributionSettings.updates, hasLength(2));
      expect(mapInterface.scaleBarSettings.updates, hasLength(2));
      expect(mapInterface.compassSettings.updates, hasLength(2));
    },
  );
}

final class _TestMapPlatform extends MapboxMapsFlutterPlatform {
  ViewportState? viewport;
  void Function(MapEvent)? onMapEvent;
  PlatformMapCreatedCallback? onMapCreated;

  @override
  Widget buildView({
    required String styleUri,
    PlatformMapCreatedCallback? onMapCreated,
    ViewportState? viewport,
    ViewportTransition? viewportTransition,
    void Function(bool)? viewportTransitionCompletion,
    void Function(MapEvent)? onMapEvent,
    MapOptions? mapOptions,
    bool? textureView,
    // ignore: experimental_member_use
    required AndroidPlatformViewHostingMode androidHostingMode,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
    bool? isOpaque = true,
  }) {
    this.viewport = viewport;
    this.onMapEvent = onMapEvent;
    this.onMapCreated = onMapCreated;
    return const SizedBox.expand();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeMapInterface implements MapboxMapPlatformInterface {
  _FakeMapInterface({Future<void> Function()? onUpdateOrnament})
    : logoSettings = _FakeLogoSettings(onUpdateOrnament),
      attributionSettings = _FakeAttributionSettings(onUpdateOrnament),
      scaleBarSettings = _FakeScaleBarSettings(onUpdateOrnament),
      compassSettings = _FakeCompassSettings(onUpdateOrnament);

  final _FakeLogoSettings logoSettings;
  final _FakeAttributionSettings attributionSettings;
  final _FakeScaleBarSettings scaleBarSettings;
  final _FakeCompassSettings compassSettings;

  @override
  final StylePlatformInterface style = _FakeStyle();

  @override
  LogoSettingsPlatformInterface get logo => logoSettings;

  @override
  AttributionSettingsPlatformInterface get attribution => attributionSettings;

  @override
  ScaleBarSettingsPlatformInterface get scaleBar => scaleBarSettings;

  @override
  CompassSettingsPlatformInterface get compass => compassSettings;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeStyle implements StylePlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeLogoSettings implements LogoSettingsPlatformInterface {
  _FakeLogoSettings(this._onUpdate);

  final Future<void> Function()? _onUpdate;
  final List<LogoSettings> updates = <LogoSettings>[];

  @override
  Future<void> updateSettings(LogoSettings settings) {
    updates.add(settings);
    return _onUpdate?.call() ?? Future<void>.value();
  }

  @override
  Future<LogoSettings> getSettings() async => LogoSettings();
}

final class _FakeAttributionSettings
    implements AttributionSettingsPlatformInterface {
  _FakeAttributionSettings(this._onUpdate);

  final Future<void> Function()? _onUpdate;
  final List<AttributionSettings> updates = <AttributionSettings>[];

  @override
  Future<void> updateSettings(AttributionSettings settings) {
    updates.add(settings);
    return _onUpdate?.call() ?? Future<void>.value();
  }

  @override
  Future<AttributionSettings> getSettings() async => AttributionSettings();
}

final class _FakeScaleBarSettings implements ScaleBarSettingsPlatformInterface {
  _FakeScaleBarSettings(this._onUpdate);

  final Future<void> Function()? _onUpdate;
  final List<ScaleBarSettings> updates = <ScaleBarSettings>[];

  @override
  Future<void> updateSettings(ScaleBarSettings settings) {
    updates.add(settings);
    return _onUpdate?.call() ?? Future<void>.value();
  }

  @override
  Future<ScaleBarSettings> getSettings() async => ScaleBarSettings();
}

final class _FakeCompassSettings implements CompassSettingsPlatformInterface {
  _FakeCompassSettings(this._onUpdate);

  final Future<void> Function()? _onUpdate;
  final List<CompassSettings> updates = <CompassSettings>[];

  @override
  Future<void> updateSettings(CompassSettings settings) {
    updates.add(settings);
    return _onUpdate?.call() ?? Future<void>.value();
  }

  @override
  Future<CompassSettings> getSettings() async => CompassSettings();
}

MapLoadedEventData _loadedEvent() => MapLoadedEventData(
  timeInterval: EventTimeInterval(
    begin: DateTime.utc(2026),
    end: DateTime.utc(2026),
  ),
);
