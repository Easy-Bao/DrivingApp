import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/driver_profile/data/datasources/driver_profile_remote_data_source.dart';
import 'package:passenger/src/features/driver_profile/data/repositories/driver_photo_repository_impl.dart';

class _MockDataSource extends Mock implements DriverProfileRemoteDataSource {}

void main() {
  late _MockDataSource dataSource;
  late DriverPhotoRepositoryImpl photos;

  setUp(() {
    dataSource = _MockDataSource();
    photos = DriverPhotoRepositoryImpl(dataSource: dataSource);
  });

  test('loads each driver photo once', () async {
    when(() => dataSource.fetchPhoto('9')).thenAnswer((_) async => [1, 2, 3]);

    final results = await Future.wait([photos.fetch('9'), photos.fetch(' 9 ')]);
    await photos.fetch('9');

    expect(results, everyElement([1, 2, 3]));
    expect(photos.cached('9'), [1, 2, 3]);
    verify(() => dataSource.fetchPhoto('9')).called(1);
  });

  test('tries again after a driver had no photo to show', () async {
    when(() => dataSource.fetchPhoto('9')).thenThrow(Exception('not found'));
    expect(await photos.fetch('9'), isNull);

    when(() => dataSource.fetchPhoto('9')).thenAnswer((_) async => [4]);
    expect(await photos.fetch('9'), [4]);
  });

  test('keeps nothing from the last account after sign out', () async {
    final response = Completer<List<int>>();
    when(() => dataSource.fetchPhoto('9')).thenAnswer((_) => response.future);

    final loading = photos.fetch('9');
    photos.clear();
    response.complete([1]);

    expect(await loading, isNull);
    expect(photos.cached('9'), isNull);
  });
}
