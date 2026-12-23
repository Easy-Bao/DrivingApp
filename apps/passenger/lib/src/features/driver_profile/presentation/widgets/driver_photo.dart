import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_photo_repository.dart';

class DriverPhoto extends StatefulWidget {
  const DriverPhoto({
    super.key,
    required this.driverId,
    required this.size,
    required this.fallback,
  });

  final String? driverId;
  final double size;
  final Widget fallback;

  @override
  State<DriverPhoto> createState() => _DriverPhotoState();
}

class _DriverPhotoState extends State<DriverPhoto> {
  static const _faceAlignment = Alignment(0, -0.3);

  Uint8List? _photo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(DriverPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.driverId != widget.driverId) _load();
  }

  void _load() {
    final driverId = widget.driverId?.trim() ?? '';
    final photos = context.read<DriverPhotoRepository?>();
    _photo = driverId.isEmpty ? null : photos?.cached(driverId);
    if (_photo != null || driverId.isEmpty || photos == null) return;
    unawaited(_fetch(photos, driverId));
  }

  Future<void> _fetch(DriverPhotoRepository photos, String driverId) async {
    final photo = await photos.fetch(driverId);
    if (!mounted || photo == null || widget.driverId?.trim() != driverId) {
      return;
    }
    setState(() => _photo = photo);
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    if (photo == null) return widget.fallback;
    final size = widget.size;
    return ClipOval(
      child: Image.memory(
        photo,
        key: const ValueKey<String>('driver-photo'),
        width: size,
        height: size,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
        fit: BoxFit.cover,
        alignment: _faceAlignment,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => widget.fallback,
      ),
    );
  }
}
