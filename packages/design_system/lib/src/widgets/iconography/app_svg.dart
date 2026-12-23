import 'dart:typed_data';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

/// A picture that is compiled from its SVG file when the app is built.
///
/// [asset] is the path inside the asset folder without the extension, such as
/// `vehicles/tricycle`.
class const AppSvg(
  this.asset, {
  super.key,
  this.width,
  this.height,
  this.fit = BoxFit.contain,
  this.colorFilter,
  this.semanticsLabel,
  this.errorBuilder,
  this.isCached = false,
}) extends StatelessWidget {
  final String asset;
  final double? width;
  final double? height;
  final BoxFit fit;
  final ColorFilter? colorFilter;
  final String? semanticsLabel;
  final SvgErrorWidgetBuilder? errorBuilder;

  /// Draws the picture once and reuses that image on its own layer. Use it for
  /// a picture that moves or gets clipped on every frame.
  final bool isCached;

  static BytesLoader loader(String asset) => _CompiledSvgLoader(asset);

  @override
  Widget build(BuildContext context) {
    final picture = SvgPicture(
      loader(asset),
      width: width,
      height: height,
      fit: fit,
      colorFilter: colorFilter,
      semanticsLabel: semanticsLabel,
      excludeFromSemantics: semanticsLabel == null,
      errorBuilder: errorBuilder,
      renderingStrategy: isCached
          ? RenderingStrategy.raster
          : RenderingStrategy.picture,
    );
    return isCached ? RepaintBoundary(child: picture) : picture;
  }
}

/// Keeps the loaded bytes, so a picture that comes back shows without another
/// trip to the asset bundle.
class const _CompiledSvgLoader(String asset) extends AssetBytesLoader {
  this : super('assets/$asset.svg', packageName: 'design_system');

  @override
  Future<ByteData> loadBytes(BuildContext? context) =>
      svg.cache.putIfAbsent(cacheKey(context), () => super.loadBytes(context));
}
