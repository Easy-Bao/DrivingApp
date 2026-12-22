import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:material_ui/material_ui.dart';

class const DocumentPhotoFrame({
  super.key,
  required this.type,
  required this.bytes,
  required this.onTakePhoto,
}) extends StatelessWidget {
  final DriverDocumentType type;
  final Uint8List? bytes;
  final VoidCallback? onTakePhoto;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final photo = bytes;
    final radius = BorderRadius.circular(AppRadius.lg);
    final decoration = BoxDecoration(
      color: colors.surfaceContainerHighest,
      borderRadius: radius,
    );
    if (photo == null) {
      return ExcludeSemantics(
        child: InkWell(
          onTap: onTakePhoto,
          canRequestFocus: false,
          borderRadius: radius,
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          child: Container(
            key: const ValueKey('driver-document-empty-preview'),
            height: 200,
            decoration: decoration,
            alignment: Alignment.center,
            child: AppIcon(AppIcons.camera, size: 40, color: colors.onSurface),
          ),
        ),
      );
    }
    final cacheWidth = (560 * MediaQuery.devicePixelRatioOf(context)).round();
    return Semantics(
      image: true,
      label: 'Your ${type.label.toLowerCase()} photo',
      child: Container(
        key: const ValueKey('driver-document-photo-preview'),
        constraints: const BoxConstraints(minHeight: 200, maxHeight: 480),
        decoration: decoration,
        clipBehavior: Clip.antiAlias,
        child: Image.memory(
          photo,
          width: double.infinity,
          cacheWidth: cacheWidth > 0 ? cacheWidth : null,
          fit: BoxFit.cover,
          errorBuilder: (context, _, _) => Center(
            heightFactor: 1,
            child: Text(
              'Preview unavailable',
              style: context.textStyles.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
