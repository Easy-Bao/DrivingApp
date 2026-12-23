import 'dart:typed_data';

import 'package:driver/src/features/profile/presentation/bloc/photo/driver_photo_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class const DriverAvatar({
  super.key,
  required this.size,
  this.photoSize,
  required this.child,
}) extends StatelessWidget {
  final double size;
  final double? photoSize;
  final Widget child;

  static const photoAlignment = Alignment(0, -0.3);

  static int cacheWidthFor(BuildContext context, double size) =>
      (size * MediaQuery.devicePixelRatioOf(context)).ceil();

  @override
  Widget build(BuildContext context) {
    final photo = context.watch<DriverPhotoCubit?>()?.state;
    final shownSize = photo == null ? size : photoSize ?? size;
    return SizedBox.square(
      dimension: shownSize,
      child: photo == null
          ? child
          : _DriverPhoto(bytes: photo, size: shownSize, fallback: child),
    );
  }
}

class const _DriverPhoto({
  required this.bytes,
  required this.size,
  required this.fallback,
}) extends StatelessWidget {
  final Uint8List bytes;
  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.memory(
        bytes,
        key: const ValueKey<String>('driver-photo'),
        width: size,
        height: size,
        cacheWidth: DriverAvatar.cacheWidthFor(context, size),
        fit: BoxFit.cover,
        alignment: DriverAvatar.photoAlignment,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
