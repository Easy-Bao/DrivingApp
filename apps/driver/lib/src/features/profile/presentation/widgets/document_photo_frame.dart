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
    return _PhotoPreview(
      key: const ValueKey('driver-document-photo-preview'),
      label: 'Your ${type.label.toLowerCase()} photo',
      bytes: photo,
    );
  }
}

class const SentDocumentFrame({
  super.key,
  required this.document,
  required this.bytes,
  required this.isUnavailable,
  required this.onRetry,
}) extends StatelessWidget {
  final DriverDocument document;
  final Uint8List? bytes;
  final bool isUnavailable;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final photo = bytes;
    if (photo != null) {
      return _PhotoPreview(
        key: const ValueKey('driver-document-sent-photo'),
        label: 'The ${document.type.label.toLowerCase()} photo you sent',
        bytes: photo,
      );
    }
    final muted = context.textStyles.bodyMedium?.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 200),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      alignment: Alignment.center,
      child: !document.isPhoto
          ? Text('You sent a PDF file.', style: muted)
          : isUnavailable
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Your photo could not be loaded.',
                  textAlign: TextAlign.center,
                  style: muted,
                ),
                TextButton(
                  key: const ValueKey('driver-document-sent-photo-retry'),
                  onPressed: onRetry,
                  child: const Text('Try again'),
                ),
              ],
            )
          : const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: 'Loading your photo',
              ),
            ),
    );
  }
}

class const _PhotoPreview({super.key, required this.label, required this.bytes})
    extends StatelessWidget {
  final String label;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final cacheWidth = (560 * MediaQuery.devicePixelRatioOf(context)).round();
    return Semantics(
      image: true,
      label: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 200, maxHeight: 480),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.memory(
          bytes,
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
