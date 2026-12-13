import 'package:design_system/src/tokens/app_icons.dart';
import 'package:flutter/widgets.dart';

/// Renders an [AppIcons] glyph with its 30% opacity duotone secondary HUD layer
/// aligned directly behind the primary solid glyph from the bundled icon font.
///
/// The primary layer is rendered as a standard [Icon] so `find.byIcon` and
/// single-`Icon` widget queries continue to match, while the secondary backing
/// layer uses a semantics-excluded [RichText] locked to [TextScaler.noScaling].
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.secondaryOpacity = 0.30,
    this.semanticLabel,
    this.textDirection,
  });

  final IconData icon;
  final double? size;
  final Color? color;
  final double secondaryOpacity;
  final String? semanticLabel;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final secondary = AppIcons.secondaryOf(icon);
    final primaryIcon = Icon(
      icon,
      size: size,
      color: color,
      semanticLabel: semanticLabel,
      textDirection: textDirection,
    );

    if (secondary == null || secondaryOpacity <= 0) {
      return primaryIcon;
    }

    final iconTheme = IconTheme.of(context);
    final effectiveSize = size ?? iconTheme.size ?? 24.0;
    final effectiveColor = color ?? iconTheme.color;
    final effectiveDirection =
        textDirection ?? Directionality.maybeOf(context) ?? TextDirection.ltr;
    final clampedOpacity = secondaryOpacity.clamp(0.0, 1.0);
    final secondaryColor = effectiveColor?.withValues(
      alpha: (effectiveColor.a * clampedOpacity).clamp(0.0, 1.0),
    );

    return SizedBox(
      width: effectiveSize,
      height: effectiveSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ExcludeSemantics(
            child: RichText(
              overflow: TextOverflow.visible,
              textDirection: effectiveDirection,
              textScaler: TextScaler.noScaling,
              text: TextSpan(
                text: String.fromCharCode(secondary.codePoint),
                style: TextStyle(
                  inherit: false,
                  color: secondaryColor,
                  fontSize: effectiveSize,
                  height: 1.0,
                  fontFamily: secondary.fontFamily,
                  package: secondary.fontPackage,
                ),
              ),
            ),
          ),
          primaryIcon,
        ],
      ),
    );
  }
}
