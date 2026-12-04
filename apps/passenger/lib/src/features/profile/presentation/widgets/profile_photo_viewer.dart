import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_avatar.dart';

/// Opens a centered circular profile photo viewer over a blurred backdrop.
Future<void> showProfilePhotoViewer(
  BuildContext context, {
  required String imagePath,
  required String imageData,
}) {
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.transparent,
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

  static const double _maxCircleDiameter = 420;
  static const double _verticalChromeInset = 160;
  static const double _backdropBlurSigma = 18;
  static const double _backdropScrimAlpha = 0.42;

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
          fit: BoxFit.cover,
          gaplessPlayback: true,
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
              child: GestureDetector(
                key: const ValueKey<String>('passenger-photo-viewer-backdrop'),
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).maybePop(),
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: _backdropBlurSigma,
                      sigmaY: _backdropBlurSigma,
                    ),
                    child: ColoredBox(
                      color: Colors.black.withValues(
                        alpha: _backdropScrimAlpha,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxHorizontal = math.max(
                    0.0,
                    constraints.maxWidth - AppSpacing.xl * 2,
                  );
                  final maxVertical = math.max(
                    0.0,
                    constraints.maxHeight - _verticalChromeInset,
                  );
                  final circleDiameter = math.min(
                    math.min(maxHorizontal, maxVertical),
                    _maxCircleDiameter,
                  );

                  return Center(
                    child: Semantics(
                      image: true,
                      label: 'Profile picture',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {},
                        child: InteractiveViewer(
                          minScale: 1,
                          maxScale: 4,
                          clipBehavior: Clip.none,
                          child: SizedBox.square(
                            key: const ValueKey<String>(
                              'passenger-photo-viewer-circle',
                            ),
                            dimension: circleDiameter,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.28),
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    blurRadius: 28,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(2.5),
                                child: ClipOval(
                                  child: ColoredBox(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    child: SizedBox.expand(child: buildPhoto()),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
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
                          backgroundColor: Colors.black.withValues(alpha: 0.36),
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
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => _buildUnavailableState(context),
    );
  }

  Widget _buildUnavailableState(BuildContext context) {
    return Center(
      child: Padding(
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
      ),
    );
  }
}
