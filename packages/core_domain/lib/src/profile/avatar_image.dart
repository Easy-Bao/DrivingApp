import 'dart:typed_data';

import 'package:freezed_annotation/freezed_annotation.dart';

part 'avatar_image.freezed.dart';

/// Downloaded profile photo bytes.
///
/// Equality uses [version] only, so comparing profiles or states never walks
/// the image bytes. Whoever loads a new photo gives it a new version.
@immutable
@Freezed(equal: false)
abstract class AvatarImage with _$AvatarImage {
  const factory AvatarImage(Uint8List bytes, {required int version}) =
      _AvatarImage;

  const AvatarImage._();

  @override
  bool operator ==(Object other) =>
      other is AvatarImage && other.version == version;

  @override
  int get hashCode => version.hashCode;
}
