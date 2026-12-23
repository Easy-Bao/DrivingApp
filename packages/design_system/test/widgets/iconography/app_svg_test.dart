import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:design_system/design_system.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics_compat.dart'
    show RenderingStrategy;

void main() {
  Future<Uint8List> pixels(PictureInfo info) async {
    final scale = 192 / info.size.longestSide;
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawColor(Colors.white, BlendMode.src)
      ..scale(scale)
      ..drawPicture(info.picture);
    final image = await recorder.endRecording().toImage(
      (info.size.width * scale).round(),
      (info.size.height * scale).round(),
    );
    final bytes = await image.toByteData();
    image.dispose();
    info.picture.dispose();
    return bytes!.buffer.asUint8List();
  }

  testWidgets('every compiled picture looks exactly like its SVG file', (
    tester,
  ) async {
    final files = Directory('assets')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.svg'));
    expect(files, isNotEmpty);
    await tester.runAsync(() async {
      for (final file in files) {
        final asset = file.path
            .replaceFirst('assets/', '')
            .replaceFirst('.svg', '');
        final source = await vg.loadPicture(
          SvgStringLoader(file.readAsStringSync()),
          null,
        );
        final compiled = await vg.loadPicture(AppSvg.loader(asset), null);
        expect(compiled.size, source.size, reason: asset);
        expect(await pixels(compiled), await pixels(source), reason: asset);
      }
    });
  });

  testWidgets('a cached picture is drawn once on its own layer', (
    tester,
  ) async {
    for (final isCached in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: AppSvg('vehicles/tricycle', width: 40, isCached: isCached),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<SvgPicture>(find.byType(SvgPicture)).renderingStrategy,
        isCached ? RenderingStrategy.raster : RenderingStrategy.picture,
      );
      expect(
        find.descendant(
          of: find.byType(AppSvg),
          matching: find.byType(RepaintBoundary),
        ),
        isCached ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
    }
  });
}
