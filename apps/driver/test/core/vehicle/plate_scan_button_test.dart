import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/vehicle/plate_scan_button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final found = <String>[];
  late File photo;

  setUp(() {
    found.clear();
    photo = File(
      '${Directory.systemTemp.createTempSync('plate').path}/plate.jpg',
    )..writeAsBytesSync([1]);
    addTearDown(() => photo.parent.deleteSync(recursive: true));
  });

  Future<void> scan(
    WidgetTester tester,
    Future<Object?> Function(MethodCall call) read, {
    Future<XFile?> Function()? takePhoto,
  }) async {
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(PlateScanButton.channel, read);
    addTearDown(
      () => messenger.setMockMethodCallHandler(PlateScanButton.channel, null),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: PlateScanButton(
            onPlateFound: found.add,
            takePhoto: takePhoto ?? () async => XFile(photo.path),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Scan plate number'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  const missing = 'No plate number found. Move closer or type it.';

  testWidgets('returns the plate and deletes the photo', (tester) async {
    MethodCall? sent;
    await scan(tester, (call) async {
      sent = call;
      return ['TOYOTA', 'ABC 123'];
    });
    expect(sent?.method, 'readLines');
    expect(sent?.arguments, photo.path);
    expect(found, ['ABC 123']);
    expect(photo.existsSync(), isFalse);
    expect(find.text(missing), findsNothing);
  });

  testWidgets('asks to type it when no plate can be read', (tester) async {
    await scan(tester, (_) async => ['FOR HIRE']);
    expect(found, isEmpty);
    expect(find.text(missing), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await scan(tester, (_) => throw PlatformException(code: 'unreadable'));
    expect(found, isEmpty);
    expect(find.text(missing), findsOneWidget);
  });

  testWidgets('explains a refused camera and ignores a closed one', (
    tester,
  ) async {
    await scan(
      tester,
      (_) async => null,
      takePhoto: () => throw PlatformException(code: 'camera_access_denied'),
    );
    expect(
      find.text('Allow camera access in Settings to scan your plate.'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await scan(tester, (_) async => null, takePhoto: () async => null);
    expect(find.byType(SnackBar), findsNothing);
    expect(found, isEmpty);
  });

  testWidgets('is offered only where plates can be read', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await tester.pumpWidget(
      MaterialApp(home: PlateScanButton(onPlateFound: found.add)),
    );
    debugDefaultTargetPlatformOverride = null;
    expect(find.byType(IconButton), findsNothing);
  });
}
