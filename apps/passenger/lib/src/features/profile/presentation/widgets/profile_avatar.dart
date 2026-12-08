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
    this.heroTag,
    this.hidePhoto = false,
    this.onCameraTap,
  });

  final String initials;
  final String? imagePath;
  final AvatarImage? image;
  final double size;
  final Object? heroTag;
  final bool hidePhoto;
  final VoidCallback? onCameraTap;

  static const double ringOutlineWidth = 1;
  static const double ringInset = 3;

  static int cacheWidthFor(BuildContext context, double size) =>
      (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(1, 1024);

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final cameraButtonSize = size * 0.34 < AppSize.minimumTouchTarget
        ? AppSize.minimumTouchTarget
        : size * 0.34;
    final cameraIconSize = size * 0.16 < 16 ? 16.0 : size * 0.16;
    final cacheWidth = cacheWidthFor(context, size);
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
      padding: const EdgeInsets.all(ringInset),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colorScheme.surfaceContainerLowest,
        border: Border.all(
          color: colorScheme.outlineVariant,
          width: ringOutlineWidth,
        ),
      ),
      child: ClipOval(child: SizedBox.expand(child: avatar)),
    );

    final heroTag = this.heroTag;
    final framedAvatar = heroTag == null
        ? avatarCircle
        : HeroMode(
            enabled: !AppMotion.reduceMotion(context),
            child: Hero(
              tag: heroTag,
              createRectTween: (begin, end) =>
                  MaterialRectCenterArcTween(begin: begin, end: end),
              flightShuttleBuilder:
                  (
                    flightContext,
                    animation,
                    flightDirection,
                    fromHeroContext,
                    toHeroContext,
                  ) {
                    final targetHero = toHeroContext.widget as Hero;
                    return Material(
                      type: MaterialType.transparency,
                      child: FittedBox(
                        child: SizedBox.square(
                          dimension: size,
                          child: targetHero.child,
                        ),
                      ),
                    );
                  },
              child: avatarCircle,
            ),
          );

    final photo = Visibility(
      key: const ValueKey<String>('passenger-profile-avatar-photo'),
      visible: !hidePhoto,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: framedAvatar,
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
                  overlayColor: AppQuietInteraction.focusOverlay(
                    colorScheme.primary,
                  ),
                  child: photo,
                ),
              ),
            )
          else
            ExcludeSemantics(child: photo),
          if (onCameraTap != null)
            Positioned(
              right: -4,
              bottom: -4,
              child: Tooltip(
                message: 'Change profile photo',
                excludeFromSemantics: true,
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
                    overlayColor: AppQuietInteraction.focusOverlay(
                      colorScheme.primary,
                      alpha: 0.16,
                    ),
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
        child: FittedBox(
          fit: BoxFit.scaleDown,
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
      ),
    );
  }
}
