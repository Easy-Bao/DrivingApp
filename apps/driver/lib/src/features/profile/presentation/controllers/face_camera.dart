import 'package:flutter/services.dart';

final class FaceCamera {
  FaceCamera._();

  static const channel = MethodChannel('easyride/face_capture');

  static Future<String?> takePhoto() =>
      channel.invokeMethod<String>('takePhoto');
}
