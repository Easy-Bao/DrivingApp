import 'dart:typed_data';

import 'package:freezed_annotation/freezed_annotation.dart';

part 'vehicle_photo_state.freezed.dart';

@freezed
abstract class VehiclePhotoState with _$VehiclePhotoState {
  const factory VehiclePhotoState({
    Uint8List? photo,
    @Default(false) bool isNeeded,
  }) = _VehiclePhotoState;
}
