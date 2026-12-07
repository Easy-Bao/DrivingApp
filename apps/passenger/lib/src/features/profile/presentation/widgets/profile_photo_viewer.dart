import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showProfilePhotoViewer(
  BuildContext context, {
  required String imagePath,
  required AvatarImage? image,
}) {
  final reduceMotion = AppMotion.reduceMotion(context);
  return showGeneralDialog<void>(
    context: context,
    barrierColor: Colors.transparent,
    transitionDuration: AppMotion.resolveDuration(context, AppMotion.medium),
    pageBuilder: (_, _, _) =>
        ProfilePhotoViewer(imagePath: imagePath, image: image),
    transitionBuilder: (context, animation, _, child) {
      if (reduceMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.easeOut,
        reverseCurve: AppMotion.easeOutReverse,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class ProfilePhotoViewer extends StatelessWidget {
  const ProfilePhotoViewer({
    super.key,
    required this.imagePath,
    required this.image,
  });

  static const double _maxCircleDiameter = 420;
  static const double _verticalChromeInset = 160;
  static const double _backdropBlurSigma = 18;
  static const double _backdropScrimAlpha = 0.42;

  final String imagePath;
  final AvatarImage? image;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final scrimColor = colors.scrim;
    const foregroundColor = AppPalette.white;
    final mutedForeground = foregroundColor.withValues(alpha: 0.7);
    final decodedBytes = image?.bytes;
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
                      color: scrimColor.withValues(alpha: _backdropScrimAlpha),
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
                              position: DecorationPosition.foreground,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: mutedForeground,
                                  width: 2,
                                ),
                              ),
                              child: ClipOval(
                                child: ColoredBox(
                                  color: scrimColor.withValues(alpha: 0.35),
                                  child: SizedBox.expand(child: buildPhoto()),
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
                        style:
                            AppQuietInteraction.iconButtonStyle(
                              colors,
                              foregroundColor: foregroundColor,
                              shape: const CircleBorder(),
                            ).copyWith(
                              backgroundColor: WidgetStatePropertyAll(
                                scrimColor.withValues(alpha: 0.36),
                              ),
                              overlayColor: AppQuietInteraction.focusOverlay(
                                foregroundColor,
                                alpha: 0.16,
                              ),
                            ),
                        icon: const Icon(LucideIcons.x, size: 20),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Profile picture',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textStyles.titleMedium?.copyWith(
                              color: foregroundColor,
                              fontWeight: FontWeight.w500,
                            ),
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
    final mutedForeground = AppPalette.white.withValues(alpha: 0.7);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                LucideIcons.image_off,
                size: 32,
                color: mutedForeground,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Profile picture unavailable',
              textAlign: TextAlign.center,
              style: context.textStyles.bodyMedium?.copyWith(
                color: mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
