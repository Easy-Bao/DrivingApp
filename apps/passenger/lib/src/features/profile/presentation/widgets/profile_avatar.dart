import 'dart:io';

import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.initials,
    this.imagePath,
    this.image,
    this.size = 72,
    this.onCameraTap,
  });

  final String initials;
  final String? imagePath;
  final AvatarImage? image;
  final double size;
  final VoidCallback? onCameraTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final cameraButtonSize = size * 0.34 < AppSize.minimumTouchTarget
        ? AppSize.minimumTouchTarget
        : size * 0.34;
    final cameraIconSize = size * 0.16 < 16 ? 16.0 : size * 0.16;
    final cacheWidth = (size * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 1024);
    final path = imagePath;

    final avatar = path == null || path.isEmpty
        ? _buildFallbackImage(context, cacheWidth: cacheWidth)
        : Image.file(
            File(path),
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
            errorBuilder: (_, _, _) =>
                _buildFallbackImage(context, cacheWidth: cacheWidth),
          );

    final avatarCircle = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colorScheme.surfaceContainerLowest,
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: ClipOval(child: SizedBox.expand(child: avatar)),
    );

    final onCameraTap = this.onCameraTap;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (onCameraTap != null)
            ExcludeSemantics(
              child: Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onCameraTap,
                  customBorder: const CircleBorder(),
                  enableFeedback: false,
                  splashFactory: NoSplash.splashFactory,
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  overlayColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.focused)) {
                      return colorScheme.primary.withValues(alpha: 0.12);
                    }
                    return Colors.transparent;
                  }),
                  child: avatarCircle,
                ),
              ),
            )
          else
            ExcludeSemantics(child: avatarCircle),
          if (onCameraTap != null)
            Positioned(
              right: -4,
              bottom: -4,
              child: Semantics(
                button: true,
                label: 'Change profile photo',
                child: InkWell(
                  key: const ValueKey<String>('passenger-profile-camera'),
                  onTap: onCameraTap,
                  enableFeedback: false,
                  splashFactory: NoSplash.splashFactory,
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  overlayColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.focused)) {
                      return colorScheme.primary.withValues(alpha: 0.16);
                    }
                    return Colors.transparent;
                  }),
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: cameraButtonSize,
                    height: cameraButtonSize,
                    child: Center(
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.canvasColor,
                            width: 2.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          LucideIcons.camera,
                          size: cameraIconSize,
                          color: colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFallbackImage(BuildContext context, {required int cacheWidth}) {
    final bytes = image?.bytes;
    if (bytes == null || bytes.isEmpty) {
      return _buildInitials(context);
    }
    return Image.memory(
      bytes,
      fit: BoxFit.cover,
      cacheWidth: cacheWidth,
      errorBuilder: (_, _, _) => _buildInitials(context),
    );
  }

  Widget _buildInitials(BuildContext context) {
    return ColoredBox(
      color: context.colorScheme.primaryContainer,
      child: Center(
        child: Text(
          initials,
          style: context.textStyles.titleLarge?.copyWith(
            color: context.colorScheme.onPrimaryContainer,
            fontSize: size * 0.28,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }
}
