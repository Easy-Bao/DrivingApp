import 'dart:io';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_avatar.dart';

/// Opens a full-screen interactive viewer for the passenger's profile photo.
Future<void> showProfilePhotoViewer(
  BuildContext context, {
  required String imagePath,
  required String imageData,
}) {
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      reverseTransitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      pageBuilder: (_, animation, _) => FadeTransition(
        opacity: animation,
        child: ProfilePhotoViewer(imagePath: imagePath, imageData: imageData),
      ),
    ),
  );
}

class ProfilePhotoViewer extends StatelessWidget {
  const ProfilePhotoViewer({
    super.key,
    required this.imagePath,
    required this.imageData,
  });

  final String imagePath;
  final String imageData;

  @override
  Widget build(BuildContext context) {
    final decodedBytes = ProfileAvatar.decodeImageData(imageData);
    final trimmedPath = imagePath.trim();

    Widget buildPhoto() {
      if (trimmedPath.isNotEmpty) {
        return Image.file(
          File(trimmedPath),
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) =>
              _buildMemoryOrFallback(context, decodedBytes),
        );
      }
      return _buildMemoryOrFallback(context, decodedBytes);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        key: const ValueKey<String>('passenger-photo-viewer'),
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                image: true,
                label: 'Profile picture',
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Center(child: buildPhoto()),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    IconButton(
                      key: const ValueKey<String>(
                        'passenger-photo-viewer-close',
                      ),
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      onPressed: () => Navigator.of(context).maybePop(),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black45,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.square(
                          AppSize.minimumTouchTarget,
                        ),
                      ),
                      icon: const Icon(LucideIcons.x, size: 20),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Profile picture',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemoryOrFallback(BuildContext context, Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) {
      return _buildUnavailableState(context);
    }
    return Image.memory(
      bytes,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => _buildUnavailableState(context),
    );
  }

  Widget _buildUnavailableState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.image_off, size: 32, color: Colors.white70),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Profile picture unavailable',
            textAlign: TextAlign.center,
            style: context.textStyles.bodyMedium?.copyWith(
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}
