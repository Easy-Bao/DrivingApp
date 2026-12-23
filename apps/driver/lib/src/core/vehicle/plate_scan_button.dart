import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/vehicle/plate_number.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

class const PlateScanButton({
  super.key,
  required this.onPlateFound,
  this.enabled = true,
  this.takePhoto,
}) extends StatefulWidget {
  final ValueChanged<String> onPlateFound;
  final bool enabled;
  final Future<XFile?> Function()? takePhoto;

  static const channel = MethodChannel('easyride/plate_text');

  static bool get isSupported =>
      defaultTargetPlatform == TargetPlatform.android;

  @override
  State<PlateScanButton> createState() => _PlateScanButtonState();
}

class _PlateScanButtonState extends State<PlateScanButton> {
  bool _isReading = false;

  Future<void> _scan() async {
    if (_isReading) return;
    setState(() => _isReading = true);
    var message = 'No plate number found. Move closer or type it.';
    XFile? photo;
    try {
      photo = await (widget.takePhoto ?? _takePhoto)();
      if (photo == null) return;
      final lines = await PlateScanButton.channel.invokeListMethod<String>(
        'readLines',
        photo.path,
      );
      final plate = findPlateNumber(lines ?? const []);
      if (!mounted) return;
      if (plate != null) return widget.onPlateFound(plate);
    } on PlatformException catch (error) {
      if (error.code.contains('access_denied')) {
        message = 'Allow camera access in Settings to scan your plate.';
      }
    } finally {
      if (photo != null) unawaited(_delete(photo.path));
      if (mounted) setState(() => _isReading = false);
    }
    if (mounted) AppSnackBar.show(context, message, isError: true);
  }

  static Future<XFile?> _takePhoto() => ImagePicker().pickImage(
    source: ImageSource.camera,
    maxWidth: 1600,
    imageQuality: 90,
    requestFullMetadata: false,
  );

  static Future<void> _delete(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException catch (error) {
      developer.log('Unable to delete the plate photo.', error: error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!PlateScanButton.isSupported) return const SizedBox.shrink();
    return IconButton(
      tooltip: 'Scan plate number',
      onPressed: widget.enabled && !_isReading ? _scan : null,
      icon: _isReading
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: 'Reading plate number',
              ),
            )
          : const AppIcon(AppIcons.camera, size: 18),
    );
  }
}
