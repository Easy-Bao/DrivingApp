import 'dart:convert';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_photo_repository.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_photo.dart';

final _picture = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
);

class _Photos implements DriverPhotoRepository {
  @override
  Uint8List? cached(String driverId) => null;

  @override
  void clear() {}

  @override
  Future<Uint8List?> fetch(String driverId) async =>
      driverId == '9' ? _picture : null;
}

void main() {
  Widget host(String? driverId, {DriverPhotoRepository? photos}) {
    final page = MaterialApp(
      theme: AppTheme.main,
      home: Center(
        child: DriverPhoto(
          driverId: driverId,
          size: 48,
          fallback: const Text('AD'),
        ),
      ),
    );
    return photos == null
        ? page
        : RepositoryProvider<DriverPhotoRepository>.value(
            value: photos,
            child: page,
          );
  }

  final photo = find.byKey(const ValueKey<String>('driver-photo'));

  testWidgets('shows the photo of the driver, and only of that driver', (
    tester,
  ) async {
    final photos = _Photos();
    await tester.pumpWidget(host('9', photos: photos));
    expect(find.text('AD'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(photo, findsOneWidget);
    expect(tester.getSize(photo), const Size.square(48));

    await tester.pumpWidget(host('12', photos: photos));
    await tester.pumpAndSettle();
    expect(photo, findsNothing);
    expect(find.text('AD'), findsOneWidget);
  });

  testWidgets('keeps the fallback without a driver or a photo source', (
    tester,
  ) async {
    await tester.pumpWidget(host(null, photos: _Photos()));
    await tester.pumpAndSettle();
    expect(find.text('AD'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(host('9'));
    await tester.pumpAndSettle();
    expect(find.text('AD'), findsOneWidget);
  });
}
