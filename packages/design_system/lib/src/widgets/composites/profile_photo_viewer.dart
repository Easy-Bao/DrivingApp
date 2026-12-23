import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

Future<void> showProfilePhotoViewer(
  BuildContext context, {
  required String imagePath,
  required Uint8List? bytes,
  Alignment alignment = Alignment.center,
  double ringOutlineWidth = 0,
  double ringInset = 0,
  Rect? sourceRect,
  Rect? Function()? resolveSourceRect,
  int? previewCacheWidth,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final reduceMotion = AppMotion.reduceMotion(context);
  final barrierLabel = MaterialLocalizations.of(context)
      .modalBarrierDismissLabel;
  final route = _ProfilePhotoViewerRoute(
    themes: themes,
    barrierLabel: barrierLabel,
    reduceMotion: reduceMotion,
    imagePath: imagePath,
    bytes: bytes,
    alignment: alignment,
    ringOutlineWidth: ringOutlineWidth,
    ringInset: ringInset,
    sourceRect: sourceRect ?? resolveSourceRect?.call(),
    resolveSourceRect: resolveSourceRect,
    previewCacheWidth: previewCacheWidth,
  );
  unawaited(navigator.push<void>(route));
  return route.completed;
}

class _ProfilePhotoViewerRoute extends PopupRoute<void> {
  _ProfilePhotoViewerRoute({
    required this.themes,
    required this.barrierLabel,
    required this.reduceMotion,
    required this.imagePath,
    required this.bytes,
    required this.alignment,
    required this.ringOutlineWidth,
    required this.ringInset,
    required this.sourceRect,
    required this.resolveSourceRect,
    required this.previewCacheWidth,
  }) : _currentSourceRect = ValueNotifier<Rect?>(sourceRect);

  final CapturedThemes themes;
  @override
  final String barrierLabel;
  final bool reduceMotion;
  final String imagePath;
  final Uint8List? bytes;
  final Alignment alignment;
  final double ringOutlineWidth;
  final double ringInset;
  final Rect? sourceRect;
  final Rect? Function()? resolveSourceRect;
  final int? previewCacheWidth;
  final ValueNotifier<Rect?> _currentSourceRect;

  CurvedAnimation? _flightAnimation;
  CurvedAnimation? _backdropAnimation;
  CurvedAnimation? _chromeAnimation;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => false;

  @override
  Duration get transitionDuration =>
      reduceMotion ? Duration.zero : AppMotion.route;

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? Duration.zero : AppMotion.routeReverse;

  @override
  Animation<double> createAnimation() {
    final base = super.createAnimation();
    _flightAnimation = CurvedAnimation(
      parent: base,
      curve: AppMotion.drawer,
      reverseCurve: AppMotion.drawerReverse,
    );
    _backdropAnimation = CurvedAnimation(
      parent: base,
      curve: AppMotion.easeOut,
      reverseCurve: AppMotion.easeOutReverse,
    );
    _chromeAnimation = CurvedAnimation(
      parent: base,
      curve: const Interval(0.18, 1.0, curve: AppMotion.easeOut),
      reverseCurve: const Interval(0.35, 1.0, curve: AppMotion.easeOutReverse),
    );
    return base;
  }

  @override
  bool didPop(void result) {
    final remeasured = resolveSourceRect?.call();
    if (remeasured != null && !remeasured.isEmpty) {
      _currentSourceRect.value = remeasured;
    }
    return super.didPop(result);
  }

  @override
  void dispose() {
    _currentSourceRect.dispose();
    _flightAnimation?.dispose();
    _backdropAnimation?.dispose();
    _chromeAnimation?.dispose();
    super.dispose();
  }

  static Rect _selectedSubScreen(BuildContext context, {Offset? anchorPoint}) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final subScreens = DisplayFeatureSubScreen.subScreensInBounds(
      Offset.zero & size,
      DisplayFeatureSubScreen.avoidBounds(mediaQuery),
    );
    final rawAnchor =
        anchorPoint ??
        switch (Directionality.maybeOf(context) ?? TextDirection.ltr) {
          TextDirection.rtl => const Offset(double.maxFinite, 0),
          TextDirection.ltr => Offset.zero,
        };
    final anchor = Offset(
      rawAnchor.dx.clamp(0.0, size.width).toDouble(),
      rawAnchor.dy.clamp(0.0, size.height).toDouble(),
    );
    var closest = subScreens.first;
    var bestDistance = _distanceToRect(anchor, closest);
    for (final screen in subScreens.skip(1)) {
      final distance = _distanceToRect(anchor, screen);
      if (distance < bestDistance) {
        closest = screen;
        bestDistance = distance;
      }
    }
    return closest;
  }

  static double _distanceToRect(Offset point, Rect rect) {
    final dx = point.dx < rect.left
        ? rect.left - point.dx
        : point.dx > rect.right
        ? point.dx - rect.right
        : 0.0;
    final dy = point.dy < rect.top
        ? rect.top - point.dy
        : point.dy > rect.bottom
        ? point.dy - rect.bottom
        : 0.0;
    return Offset(dx, dy).distance;
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final anchorPoint = sourceRect?.center;
    final subScreen = _selectedSubScreen(context, anchorPoint: anchorPoint);

    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: DisplayFeatureSubScreen(
        anchorPoint: anchorPoint,
        child: ValueListenableBuilder<Rect?>(
          valueListenable: _currentSourceRect,
          builder: (context, currentSourceRect, _) => themes.wrap(
            ProfilePhotoViewer(
              imagePath: imagePath,
              bytes: bytes,
              alignment: alignment,
              ringOutlineWidth: ringOutlineWidth,
              ringInset: ringInset,
              sourceRect: currentSourceRect?.shift(-subScreen.topLeft),
              previewCacheWidth: previewCacheWidth,
              flightAnimation: _flightAnimation,
              backdropAnimation: _backdropAnimation,
              chromeAnimation: _chromeAnimation,
            ),
          ),
        ),
      ),
    );
  }
}

class ProfilePhotoViewer extends StatelessWidget {
  const ProfilePhotoViewer({
    super.key,
    required this.imagePath,
    required this.bytes,
    this.alignment = Alignment.center,
    this.ringOutlineWidth = 0,
    this.ringInset = 0,
    this.sourceRect,
    this.previewCacheWidth,
    this.flightAnimation,
    this.backdropAnimation,
    this.chromeAnimation,
  });

  static const double _maxCircleDiameter = 420;
  static const double _verticalChromeInset = 160;
  static const double _backdropBlurSigma = 18;
  static const double _backdropScrimAlpha = 0.42;
  static const double _chromeScrimAlpha = 0.6;
  static const Curve _ringBlendCurve = Interval(0, 0.45);
  static const double _chromeScrimOverhang = AppSpacing.xxxl;

  final String imagePath;
  final Uint8List? bytes;
  final Alignment alignment;
  final double ringOutlineWidth;
  final double ringInset;
  final Rect? sourceRect;
  final int? previewCacheWidth;
  final Animation<double>? flightAnimation;
  final Animation<double>? backdropAnimation;
  final Animation<double>? chromeAnimation;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final scrimColor = colors.scrim;
    const foregroundColor = AppPalette.white;
    final mutedForeground = foregroundColor.withValues(alpha: 0.7);
    final decodedBytes = bytes;
    final trimmedPath = imagePath.trim();
    final reduceMotion = AppMotion.reduceMotion(context);
    final effectiveBackdrop = reduceMotion ? null : backdropAnimation;
    final effectiveFlight = reduceMotion ? null : flightAnimation;
    final effectiveChrome = reduceMotion ? null : chromeAnimation;

    Widget? buildPreview() {
      final cacheWidth = previewCacheWidth;
      if (cacheWidth == null) return null;
      Widget hideOnError(BuildContext _, Object _, StackTrace? _) =>
          const SizedBox.shrink();
      if (trimmedPath.isNotEmpty) {
        return Image.file(
          File(trimmedPath),
          key: const ValueKey<String>('profile-photo-viewer-preview'),
          fit: BoxFit.cover,
          alignment: alignment,
          cacheWidth: cacheWidth,
          errorBuilder: hideOnError,
        );
      }
      if (decodedBytes == null || decodedBytes.isEmpty) return null;
      return Image.memory(
        decodedBytes,
        key: const ValueKey<String>('profile-photo-viewer-preview'),
        fit: BoxFit.cover,
        alignment: alignment,
        cacheWidth: cacheWidth,
        errorBuilder: hideOnError,
      );
    }

    final preview = buildPreview();
    final ImageFrameBuilder? frameBuilder = preview == null
        ? null
        : (_, child, frame, _) => frame == null ? preview : child;

    Widget buildPhoto() {
      if (trimmedPath.isNotEmpty) {
        return Image.file(
          File(trimmedPath),
          fit: BoxFit.cover,
          alignment: alignment,
          gaplessPlayback: true,
          frameBuilder: frameBuilder,
          errorBuilder: (_, _, _) => _buildMemoryOrFallback(
            context,
            decodedBytes,
            frameBuilder: frameBuilder,
          ),
        );
      }
      return _buildMemoryOrFallback(
        context,
        decodedBytes,
        frameBuilder: frameBuilder,
      );
    }

    final backdrop = GestureDetector(
      key: const ValueKey<String>('profile-photo-viewer-backdrop'),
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
    );

    final chromeScrim = Positioned(
      left: 0,
      top: 0,
      right: 0,
      bottom: -_chromeScrimOverhang,
      child: IgnorePointer(
        child: DecoratedBox(
          key: const ValueKey<String>('profile-photo-viewer-chrome-scrim'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const <double>[0, 0.55, 1],
              colors: <Color>[
                scrimColor.withValues(alpha: _chromeScrimAlpha),
                scrimColor.withValues(alpha: _chromeScrimAlpha * 0.75),
                scrimColor.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );

    final topBar = Stack(
      clipBehavior: Clip.none,
      children: [
        chromeScrim,
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                AppPressable(
                  child: IconButton(
                    key: const ValueKey<String>('profile-photo-viewer-close'),
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    style:
                        AppQuietInteraction.iconButtonStyle(
                          colors,
                          foregroundColor: foregroundColor,
                          overlayBaseColor: foregroundColor,
                          focusAlpha: 0.16,
                          shape: const CircleBorder(),
                        ).copyWith(
                          backgroundColor: const WidgetStatePropertyAll(
                            Colors.transparent,
                          ),
                          surfaceTintColor: const WidgetStatePropertyAll(
                            Colors.transparent,
                          ),
                        ),
                    icon: const AppIcon(AppIcons.close, size: 22),
                  ),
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
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        key: const ValueKey<String>('profile-photo-viewer'),
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            Positioned.fill(
              child: effectiveBackdrop == null
                  ? backdrop
                  : FadeTransition(opacity: effectiveBackdrop, child: backdrop),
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

                  final flight = effectiveFlight;
                  final candidateOrigin = sourceRect;
                  final originRect =
                      flight != null &&
                          circleDiameter > 0 &&
                          candidateOrigin != null &&
                          !candidateOrigin.isEmpty
                      ? candidateOrigin
                      : null;
                  final startScale = originRect == null
                      ? 1.0
                      : (originRect.shortestSide / circleDiameter).clamp(
                          0.15,
                          1.0,
                        );

                  final photo = ClipOval(
                    child: ColoredBox(
                      color: scrimColor.withValues(alpha: 0.35),
                      child: SizedBox.expand(child: buildPhoto()),
                    ),
                  );

                  Widget viewerFrame(Widget child, {double borderAlpha = 1}) =>
                      DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: mutedForeground.withValues(
                              alpha: mutedForeground.a * borderAlpha,
                            ),
                            width: 2,
                          ),
                        ),
                        child: child,
                      );

                  final framedPhoto = originRect != null && flight != null
                      ? AnimatedBuilder(
                          animation: flight,
                          child: photo,
                          builder: (context, child) {
                            final blend = _ringBlendCurve.transform(
                              flight.value.clamp(0.0, 1.0),
                            );
                            final pixel = 1 / startScale;
                            final avatarInset =
                                (ringOutlineWidth + ringInset) * pixel;
                            return CustomPaint(
                              foregroundPainter: _AvatarRingPainter(
                                opacity: 1 - blend,
                                outlineWidth: ringOutlineWidth * pixel,
                                insetWidth: ringInset * pixel,
                                outlineColor: colors.outlineVariant,
                                insetColor: colors.surfaceContainerLowest,
                              ),
                              child: viewerFrame(
                                Padding(
                                  padding: EdgeInsets.all(
                                    avatarInset * (1 - blend),
                                  ),
                                  child: child,
                                ),
                                borderAlpha: blend,
                              ),
                            );
                          },
                        )
                      : viewerFrame(photo);

                  final photoCircle = Semantics(
                    image: true,
                    label: 'Photo',
                    hint: 'Pinch to zoom',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                      child: _ZoomablePhoto(
                        flightAnimation: effectiveFlight,
                        child: RepaintBoundary(
                          child: SizedBox.square(
                            key: const ValueKey<String>(
                              'profile-photo-viewer-circle',
                            ),
                            dimension: circleDiameter,
                            child: framedPhoto,
                          ),
                        ),
                      ),
                    ),
                  );

                  if (effectiveFlight == null || circleDiameter <= 0) {
                    return Center(child: photoCircle);
                  }

                  if (originRect != null && flight != null) {
                    final targetCenter = Offset(
                      constraints.maxWidth / 2,
                      constraints.maxHeight / 2,
                    );
                    final startOffset = originRect.center - targetCenter;

                    return Center(
                      child: AnimatedBuilder(
                        animation: effectiveFlight,
                        child: photoCircle,
                        builder: (context, child) {
                          final t = effectiveFlight.value;
                          final offset = Offset.lerp(
                            startOffset,
                            Offset.zero,
                            t,
                          )!;
                          final scale = lerpDouble(startScale, 1.0, t)!;
                          return Transform.translate(
                            offset: offset,
                            child: Transform.scale(scale: scale, child: child),
                          );
                        },
                      ),
                    );
                  }

                  return Center(
                    child: AnimatedBuilder(
                      animation: effectiveFlight,
                      child: photoCircle,
                      builder: (context, child) {
                        final t = effectiveFlight.value;
                        final opacity = (effectiveBackdrop?.value ?? t).clamp(
                          0.0,
                          1.0,
                        );
                        final scale = lerpDouble(AppMotion.enterScale, 1.0, t)!;
                        return Opacity(
                          opacity: opacity,
                          child: Transform.scale(scale: scale, child: child),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: effectiveChrome == null
                  ? topBar
                  : AnimatedBuilder(
                      animation: effectiveChrome,
                      child: topBar,
                      builder: (context, child) {
                        final t = effectiveChrome.value.clamp(0.0, 1.0);
                        return Opacity(
                          opacity: t,
                          child: Transform.translate(
                            offset: Offset(0, -6 * (1 - t)),
                            child: child,
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemoryOrFallback(
    BuildContext context,
    Uint8List? bytes, {
    ImageFrameBuilder? frameBuilder,
  }) {
    if (bytes == null || bytes.isEmpty) {
      return _buildUnavailableState(context);
    }
    return Image.memory(
      bytes,
      fit: BoxFit.cover,
      alignment: alignment,
      gaplessPlayback: true,
      frameBuilder: frameBuilder,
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
              child: AppIcon(
                AppIcons.imageOff,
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

class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({required this.flightAnimation, required this.child});

  static const double _unzoomPortion = 0.5;

  final Animation<double>? flightAnimation;
  final Widget child;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  final _transformationController = TransformationController();
  Matrix4? _closingTransform;

  @override
  void initState() {
    super.initState();
    _attach(widget.flightAnimation);
  }

  @override
  void didUpdateWidget(covariant _ZoomablePhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.flightAnimation != widget.flightAnimation) {
      _detach(oldWidget.flightAnimation);
      _attach(widget.flightAnimation);
    }
  }

  @override
  void dispose() {
    _detach(widget.flightAnimation);
    _transformationController.dispose();
    super.dispose();
  }

  void _attach(Animation<double>? animation) {
    animation
      ?..addStatusListener(_handleFlightStatus)
      ..addListener(_handleFlightTick);
  }

  void _detach(Animation<double>? animation) {
    animation
      ?..removeStatusListener(_handleFlightStatus)
      ..removeListener(_handleFlightTick);
  }

  void _handleFlightStatus(AnimationStatus status) {
    if (status != AnimationStatus.reverse) return;
    final current = _transformationController.value;
    _closingTransform = current.isIdentity() ? null : current.clone();
  }

  void _handleFlightTick() {
    final from = _closingTransform;
    final flight = widget.flightAnimation;
    if (from == null || flight == null) return;
    final progress = ((1.0 - flight.value) / _ZoomablePhoto._unzoomPortion)
        .clamp(0.0, 1.0);
    _transformationController.value = Matrix4Tween(
      begin: from,
      end: Matrix4.identity(),
    ).transform(progress);
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _transformationController,
      minScale: 1,
      maxScale: 4,
      clipBehavior: Clip.none,
      child: widget.child,
    );
  }
}

class _AvatarRingPainter extends CustomPainter {
  const _AvatarRingPainter({
    required this.opacity,
    required this.outlineWidth,
    required this.insetWidth,
    required this.outlineColor,
    required this.insetColor,
  });

  final double opacity;
  final double outlineWidth;
  final double insetWidth;
  final Color outlineColor;
  final Color insetColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0 || outlineWidth + insetWidth <= 0) return;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    canvas
      ..drawCircle(
        center,
        radius - outlineWidth - insetWidth / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = insetWidth
          ..color = insetColor.withValues(alpha: insetColor.a * opacity),
      )
      ..drawCircle(
        center,
        radius - outlineWidth / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = outlineWidth
          ..color = outlineColor.withValues(alpha: outlineColor.a * opacity),
      );
  }

  @override
  bool shouldRepaint(_AvatarRingPainter oldDelegate) =>
      oldDelegate.opacity != opacity ||
      oldDelegate.outlineWidth != outlineWidth ||
      oldDelegate.insetWidth != insetWidth ||
      oldDelegate.outlineColor != outlineColor ||
      oldDelegate.insetColor != insetColor;
}
