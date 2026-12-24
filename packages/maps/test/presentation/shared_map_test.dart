// ignore_for_file: invalid_use_of_internal_member

import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late _MapPlatform platform;
  final navigator = GlobalKey<NavigatorState>();

  setUp(() {
    platform = _MapPlatform();
    MapboxMapsFlutterPlatform.instance = platform;
    MapProvider.canLoadMaps = true;
  });

  tearDown(() => MapProvider.canLoadMaps = false);

  Future<void> pumpApp(WidgetTester tester, {bool canWarmUp = true}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          navigatorKey: navigator,
          builder: (_, child) =>
              SharedMapHost(canWarmUp: canWarmUp, child: child!),
          home: const Scaffold(body: Text('Home')),
        ),
      );

  Future<_Page> open(WidgetTester tester, String name, double latitude) async {
    final page = _Page(name: name, latitude: latitude);
    unawaited(
      navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => page.build()),
      ),
    );
    await tester.pumpAndSettle();
    return page;
  }

  Future<void> back(WidgetTester tester) async {
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
  }

  Future<MapPointAnnotationManager> addMarker(
    WidgetTester tester,
    _Page page,
  ) async => (await tester.runAsync(
    () => MapProvider.addMarker(page.controllers.last, 1, 2),
  ))!;

  testWidgets('prepares the map before any page needs it', (tester) async {
    await pumpApp(tester);
    expect(platform.created, 0);

    await tester.pump(SharedMapHost.warmUpDelay);
    await tester.pumpAndSettle();
    expect(platform.created, 1);
    expect(find.byType(AppMapView), findsNothing);
    expect(find.byType(AppMapView, skipOffstage: false), findsOneWidget);

    final page = await open(tester, 'search', 1);
    expect(platform.created, 1);
    expect(page.controllers, hasLength(1));
    expect(page.loads, 1);
    expect(platform.map.cameras.last.center!.coordinates.lat, 1);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('waits until the app allows the map to be prepared', (
    tester,
  ) async {
    await pumpApp(tester, canWarmUp: false);
    await tester.pump(SharedMapHost.warmUpDelay * 2);
    expect(platform.created, 0);

    await pumpApp(tester);
    await tester.pump(SharedMapHost.warmUpDelay);
    await tester.pumpAndSettle();
    expect(platform.created, 1);
  });

  testWidgets('does not prepare a map without a map key', (tester) async {
    MapProvider.canLoadMaps = false;
    await pumpApp(tester);
    await tester.pump(SharedMapHost.warmUpDelay * 2);
    expect(platform.created, 0);
  });

  testWidgets('lends one map to each page and gives it back', (tester) async {
    await pumpApp(tester);
    final options = await open(tester, 'options', 1);
    final marker = await addMarker(tester, options);
    expect(options.controllers.last.annotationManagers, [marker]);

    final drivers = await open(tester, 'drivers', 2);
    expect(platform.created, 1);
    expect(platform.map.annotations.removed, 1);
    expect(options.controllers.last.isReleased, isTrue);
    expect(drivers.controllers.last.isReleased, isFalse);
    expect(drivers.loads, 1);
    expect(find.byType(AppMapView), findsOneWidget);

    await back(tester);
    expect(platform.created, 1);
    expect(options.controllers, hasLength(2));
    expect(options.controllers.last.isReleased, isFalse);
    expect(options.loads, 2);
    expect(platform.map.cameras.last.center!.coordinates.lat, 1);

    await back(tester);
    expect(find.byType(AppMapView), findsNothing);
    expect(find.byType(AppMapView, skipOffstage: false), findsOneWidget);
    expect(platform.created, 1);
  });

  testWidgets('keeps a still picture on the page that is covered', (
    tester,
  ) async {
    await pumpApp(tester);
    await open(tester, 'options', 1);
    await open(tester, 'drivers', 2);
    expect(find.byType(RawImage, skipOffstage: false), findsOneWidget);

    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(RawImage, skipOffstage: false), findsNWidgets(2));

    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(RawImage, skipOffstage: false), findsNothing);
  });

  testWidgets('ignores what a covered page still asks for', (tester) async {
    await pumpApp(tester);
    final options = await open(tester, 'options', 1);
    final marker = await addMarker(tester, options);
    await open(tester, 'drivers', 2);
    final cameras = platform.map.cameras.length;

    await MapProvider.moveCamera(
      options.controllers.last,
      5,
      6,
      animate: false,
    );
    await MapProvider.replaceMarker(marker, 5, 6);
    await expectLater(
      () => MapProvider.addMarker(options.controllers.last, 5, 6),
      throwsStateError,
    );
    expect(platform.map.cameras, hasLength(cameras));
    expect(platform.map.annotations.point.updates, 0);
  });

  testWidgets('sends camera and tap events only to the page on top', (
    tester,
  ) async {
    await pumpApp(tester);
    final options = await open(tester, 'options', 1);
    final drivers = await open(tester, 'drivers', 2);
    options.idles = 0;
    drivers.idles = 0;

    platform.onMapEvent!(MapIdleEventData(timestamp: 1));
    expect(options.idles, 0);
    expect(drivers.idles, 1);
  });

  testWidgets('frees the waiting map on a memory warning, never a shown one', (
    tester,
  ) async {
    await pumpApp(tester);
    await open(tester, 'options', 1);
    tester.binding.handleMemoryPressure();
    await tester.pump();
    expect(find.byType(AppMapView), findsOneWidget);

    await back(tester);
    tester.binding.handleMemoryPressure();
    await tester.pumpAndSettle();
    expect(find.byType(AppMapView, skipOffstage: false), findsNothing);

    await open(tester, 'options', 1);
    expect(find.byType(AppMapView), findsOneWidget);
    expect(platform.created, 2);
  });

  void leaveApp(WidgetTester tester) => [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);

  void returnToApp(WidgetTester tester) => [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);

  testWidgets('keeps the prepared map while the app is away', (tester) async {
    await pumpApp(tester);
    await tester.pump(SharedMapHost.warmUpDelay);
    await tester.pumpAndSettle();

    leaveApp(tester);
    tester.binding.handleMemoryPressure();
    returnToApp(tester);
    await tester.pump(SharedMapHost.warmUpDelay);
    await tester.pumpAndSettle();

    expect(find.byType(AppMapView, skipOffstage: false), findsOneWidget);
    expect(platform.created, 1);
  });

  testWidgets('waits for the app to come back before preparing the map', (
    tester,
  ) async {
    await pumpApp(tester);
    leaveApp(tester);
    await tester.pump(SharedMapHost.warmUpDelay * 2);
    expect(platform.created, 0);

    returnToApp(tester);
    await tester.pump(SharedMapHost.warmUpDelay);
    await tester.pumpAndSettle();
    expect(platform.created, 1);
  });

  testWidgets('starts a new map when pages are replaced at once', (
    tester,
  ) async {
    await pumpApp(tester);
    await open(tester, 'options', 1);
    await open(tester, 'drivers', 2);
    unawaited(
      navigator.currentState!.pushAndRemoveUntil(
        PageRouteBuilder<void>(
          transitionDuration: Duration.zero,
          pageBuilder: (_, _, _) => const Scaffold(body: Text('Start')),
        ),
        (_) => false,
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(SharedMapHost.warmUpDelay);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(AppMapView, skipOffstage: false), findsOneWidget);
  });

  testWidgets('gives a page its own map when nothing is shared', (
    tester,
  ) async {
    final page = _Page(name: 'alone', latitude: 3);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.main, home: page.build()),
    );
    await tester.pumpAndSettle();
    expect(platform.created, 1);
    expect(page.controllers, hasLength(1));
  });
}

class _Page({required this.name, required this.latitude}) {
  final String name;
  final double latitude;
  final List<AppMapController> controllers = [];
  int loads = 0;
  int idles = 0;

  Widget build() => Scaffold(
    body: MapProvider.buildMapView(
      latitude: latitude,
      longitude: 123,
      onMapCreated: controllers.add,
      onMapLoaded: () => loads++,
      onMapIdle: (_) => idles++,
    ),
  );
}

final class _MapPlatform extends MapboxMapsFlutterPlatform {
  final map = _Map();
  int created = 0;
  void Function(MapEvent)? onMapEvent;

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
    this.onMapEvent = onMapEvent;
    return _NativeMap(
      onCreated: () {
        created++;
        onMapCreated?.call(map);
        this.onMapEvent?.call(
          MapLoadedEventData(
            timeInterval: EventTimeInterval(
              begin: DateTime.utc(2026),
              end: DateTime.utc(2026),
            ),
          ),
        );
      },
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class const _NativeMap({required this.onCreated}) extends StatefulWidget {
  final VoidCallback onCreated;

  @override
  State<_NativeMap> createState() => _NativeMapState();
}

class _NativeMapState extends State<_NativeMap> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.onCreated());
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _Map implements MapboxMapPlatformInterface {
  final List<mapbox.CameraOptions> cameras = [];

  @override
  final _Annotations annotations = _Annotations();

  @override
  final StylePlatformInterface style = _Style();

  @override
  Future<void> setCamera(mapbox.CameraOptions cameraOptions) async =>
      cameras.add(cameraOptions);

  @override
  Future<void> cancelCameraAnimation() async {}

  @override
  final logo = _LogoSettings();

  @override
  final attribution = _AttributionSettings();

  @override
  final scaleBar = _ScaleBarSettings();

  @override
  final compass = _CompassSettings();

  @override
  final gestures = _GesturesSettings();

  @override
  final location = _LocationSettings();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _LogoSettings implements LogoSettingsPlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _AttributionSettings implements AttributionSettingsPlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _ScaleBarSettings implements ScaleBarSettingsPlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _CompassSettings implements CompassSettingsPlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _GesturesSettings implements GesturesSettingsPlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.isGetter ? const Stream<Never>.empty() : Future<void>.value();
}

class _LocationSettings implements LocationSettingsPlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _Style implements StylePlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Annotations implements AnnotationManagerPlatformInterface {
  final point = _Point();
  int removed = 0;

  @override
  Future<PointAnnotationManagerPlatformInterface> createPointAnnotationManager({
    String? id,
    String? below,
  }) async => point;

  @override
  Future<void> removeAnnotationManager(
    BaseAnnotationManagerPlatformInterface manager,
  ) async => removed++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Point implements PointAnnotationManagerPlatformInterface {
  int updates = 0;

  @override
  String get id => '1';

  @override
  Future<PointAnnotation> create(PointAnnotationOptions options) async =>
      PointAnnotation(id: 'point', geometry: options.geometry);

  @override
  Future<void> update(PointAnnotation annotation) async => updates++;

  @override
  Future<void> setIconRotationAlignment(
    mapbox.IconRotationAlignment iconRotationAlignment,
  ) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
