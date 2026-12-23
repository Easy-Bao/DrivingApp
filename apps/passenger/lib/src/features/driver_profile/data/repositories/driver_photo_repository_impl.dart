import 'dart:async';
import 'dart:developer' as dev;
import 'dart:typed_data';

import 'package:passenger/src/features/driver_profile/data/datasources/driver_profile_remote_data_source.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_photo_repository.dart';

final class DriverPhotoRepositoryImpl({required this._dataSource})
    implements DriverPhotoRepository {
  static const int _maxCachedPhotos = 20;

  final DriverProfileRemoteDataSource _dataSource;
  final Map<String, Uint8List> _photos = <String, Uint8List>{};
  final Map<String, Future<Uint8List?>> _pending =
      <String, Future<Uint8List?>>{};
  int _generation = 0;

  @override
  Uint8List? cached(String driverId) => _photos[driverId.trim()];

  @override
  Future<Uint8List?> fetch(String driverId) {
    final id = driverId.trim();
    if (id.isEmpty) return Future<Uint8List?>.value();
    if (_photos[id] case final photo?) return Future<Uint8List?>.value(photo);
    final generation = _generation;
    return _pending[id] ??= _load(id, generation).whenComplete(() {
      if (generation == _generation) unawaited(_pending.remove(id));
    });
  }

  @override
  void clear() {
    _generation++;
    _photos.clear();
    _pending.clear();
  }

  Future<Uint8List?> _load(String id, int generation) async {
    try {
      final bytes = await _dataSource.fetchPhoto(id);
      if (generation != _generation || bytes.isEmpty) return null;
      if (_photos.length >= _maxCachedPhotos) {
        _photos.remove(_photos.keys.first);
      }
      return _photos[id] = Uint8List.fromList(bytes);
    } catch (error) {
      dev.log('Unable to load driver photo: ${error.runtimeType}');
      return null;
    }
  }
}
