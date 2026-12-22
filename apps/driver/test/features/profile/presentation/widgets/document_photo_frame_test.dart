import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/presentation/widgets/document_photo_frame.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<Uint8List> _photo(int width, int height) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(const Color(0xFF336699), BlendMode.src);
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  for (final (name, width, height, shownHeight) in const [
    ('an upright card', 300, 400, 480.0),
    ('a wide card', 400, 300, 270.0),
    ('a very tall photo', 300, 900, 480.0),
  ]) {
    testWidgets('$name fills the frame without a gap', (tester) async {
      final bytes = (await tester.runAsync(() => _photo(width, height)))!;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: SingleChildScrollView(
            child: Center(
              child: SizedBox(
                width: 360,
                child: DocumentPhotoFrame(
                  type: DriverDocumentType.driverLicense,
                  bytes: bytes,
                  onTakePhoto: null,
                ),
              ),
            ),
          ),
        ),
      );
      final photo = find.byType(Image);
      await tester.runAsync(
        () => precacheImage(
          tester.widget<Image>(photo).image,
          tester.element(photo),
        ),
      );
      await tester.pumpAndSettle();

      final frame = find.byKey(const ValueKey('driver-document-photo-preview'));
      expect(tester.getSize(frame), Size(360, shownHeight));
      expect(tester.getSize(photo), tester.getSize(frame));
      expect(tester.widget<Image>(photo).fit, BoxFit.cover);
    });
  }
}
