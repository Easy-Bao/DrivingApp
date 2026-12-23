import 'dart:typed_data';

abstract interface class DriverPhotoRepository {
  Uint8List? cached(String driverId);

  /// Returns null when the driver has no photo to show or it cannot load.
  Future<Uint8List?> fetch(String driverId);

  void clear();
}
