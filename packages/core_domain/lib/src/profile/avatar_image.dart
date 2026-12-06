import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Downloaded profile photo bytes.
///
/// Equality uses [version] only, so comparing profiles or states never walks
/// the image bytes. Whoever loads a new photo gives it a new version.
class const AvatarImage(this.bytes, {required this.version}) extends Equatable {
  final Uint8List bytes;
  final int version;

  @override
  List<Object?> get props => [version];
}
