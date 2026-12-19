import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/motion.dart';
import 'package:design_system/src/tokens/palette.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/transitions/page_transition.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

class ChatPicture extends StatefulWidget {
  const ChatPicture({
    super.key,
    required this.load,
    this.heroTag,
    this.isSending = false,
    this.borderRadius = BorderRadius.zero,
  });

  static const size = Size(220, 180);

  final FutureOr<Uint8List> Function() load;
  final Object? heroTag;
  final bool isSending;
  final BorderRadius borderRadius;

  @override
  State<ChatPicture> createState() => _ChatPictureState();
}

class _ChatPictureState extends State<ChatPicture> {
  Uint8List? _bytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final FutureOr<Uint8List> result;
    try {
      result = widget.load();
    } catch (_) {
      _failed = true;
      return;
    }
    if (result is Uint8List) {
      _bytes = result;
      return;
    }
    unawaited(
      result.then(
        (bytes) {
          if (mounted) setState(() => _bytes = bytes);
        },
        onError: (Object _) {
          if (mounted) setState(() => _failed = true);
        },
      ),
    );
  }

  void _retry() {
    setState(() => _failed = false);
    _load();
  }

  bool _isOpening = false;

  Future<void> _open(Uint8List bytes) async {
    if (_isOpening) return;
    _isOpening = true;
    try {
      final aspectRatio = await _aspectRatioOf(bytes);
      if (!mounted) return;
      final reduceMotion = AppMotion.reduceMotion(context);
      await Navigator.of(context).push<void>(
        PageRouteBuilder<void>(
          opaque: false,
          transitionDuration: reduceMotion ? Duration.zero : AppMotion.standard,
          reverseTransitionDuration: reduceMotion
              ? Duration.zero
              : AppMotion.medium,
          pageBuilder: (_, animation, _) => ChatPictureViewer(
            bytes: bytes,
            heroTag: widget.heroTag,
            aspectRatio: aspectRatio,
            sourceBorderRadius: widget.borderRadius,
            routeAnimation: reduceMotion
                ? null
                : cachedRouteTransitionCurve(animation),
          ),
        ),
      );
    } finally {
      _isOpening = false;
    }
  }

  static Future<double?> _aspectRatioOf(Uint8List bytes) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    try {
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width <= 0 || descriptor.height <= 0) return null;
      return descriptor.width / descriptor.height;
    } catch (_) {
      return null;
    } finally {
      descriptor?.dispose();
      buffer?.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bytes = _bytes;
    final Widget content;
    if (_failed) {
      content = Material(
        color: colors.surfaceContainerHighest,
        child: InkWell(
          onTap: _retry,
          child: Center(
            child: Text(
              'Tap to retry',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ),
      );
    } else if (bytes == null) {
      content = ColoredBox(color: colors.surfaceContainerHighest);
    } else {
      Widget image = Image.memory(
        bytes,
        fit: BoxFit.cover,
        cacheWidth: 660,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return child;
          return AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: AppMotion.resolveDuration(context, AppMotion.fast),
            curve: AppMotion.easeOut,
            child: child,
          );
        },
        errorBuilder: (context, _, _) => ColoredBox(
          color: colors.surfaceContainerHighest,
          child: Center(
            child: Text(
              'Picture unavailable',
              style: context.textStyles.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
      final heroTag = widget.heroTag;
      if (heroTag != null) image = Hero(tag: heroTag, child: image);
      content = Semantics(
        label: widget.isSending ? 'Sending picture' : 'Picture. Tap to enlarge',
        button: !widget.isSending,
        enabled: !widget.isSending,
        child: GestureDetector(
          onTap: widget.isSending ? null : () => unawaited(_open(bytes)),
          child: image,
        ),
      );
    }

    return SizedBox.fromSize(
      size: ChatPicture.size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: colors.surfaceContainerHighest, child: content),
          if (widget.isSending)
            ColoredBox(
              color: colors.scrim.withValues(alpha: 0.28),
              child: const Center(
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppPalette.white,
                    semanticsLabel: 'Sending picture',
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ChatPictureViewer extends StatefulWidget {
  const ChatPictureViewer({
    super.key,
    required this.bytes,
    this.heroTag,
    this.aspectRatio,
    this.sourceBorderRadius = BorderRadius.zero,
    this.routeAnimation,
  });

  final Uint8List bytes;
  final Object? heroTag;
  final double? aspectRatio;
  final BorderRadius sourceBorderRadius;
  final Animation<double>? routeAnimation;

  @override
  State<ChatPictureViewer> createState() => _ChatPictureViewerState();
}

class _ChatPictureViewerState extends State<ChatPictureViewer>
    with SingleTickerProviderStateMixin {
  static const double _doubleTapScale = 2.5;
  static const double _dismissDistance = 120;
  static const double _dismissVelocity = 900;
  static const double _fadeDistance = 360;

  final _transformation = TransformationController();
  final _dragOffset = ValueNotifier<double>(0);
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
  );
  Animation<Matrix4>? _zoomAnimation;
  Animation<double>? _dragAnimation;
  Offset? _doubleTapPosition;
  bool _isZoomed = false;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _settle.addListener(_onSettleTick);
  }

  @override
  void dispose() {
    _settle
      ..removeListener(_onSettleTick)
      ..dispose();
    _transformation.dispose();
    _dragOffset.dispose();
    super.dispose();
  }

  void _onSettleTick() {
    if (_zoomAnimation case final zoom?) _transformation.value = zoom.value;
    if (_dragAnimation case final drag?) _dragOffset.value = drag.value;
  }

  void _animate({Matrix4? zoomTo, double? dragTo}) {
    final curved = CurvedAnimation(parent: _settle, curve: AppMotion.easeOut);
    _zoomAnimation = zoomTo == null
        ? null
        : Matrix4Tween(
            begin: _transformation.value,
            end: zoomTo,
          ).animate(curved);
    _dragAnimation = dragTo == null
        ? null
        : Tween<double>(begin: _dragOffset.value, end: dragTo).animate(curved);
    _settle.duration = AppMotion.resolveDuration(context, AppMotion.fast);
    unawaited(_settle.forward(from: 0));
  }

  void _updateZoomed() {
    final zoomed = _transformation.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _isZoomed) setState(() => _isZoomed = zoomed);
  }

  void _toggleZoom() {
    if (_isZoomed) {
      _animate(zoomTo: Matrix4.identity());
      setState(() => _isZoomed = false);
      return;
    }
    final position =
        _doubleTapPosition ?? (context.size ?? Size.zero).center(Offset.zero);
    final zoomed = Matrix4.identity()
      ..translateByDouble(
        -position.dx * (_doubleTapScale - 1),
        -position.dy * (_doubleTapScale - 1),
        0,
        1,
      )
      ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1);
    _animate(zoomTo: zoomed);
    setState(() => _isZoomed = true);
  }

  void _prepareReturnFlight() {
    _settle.stop();
    _transformation.value = Matrix4.identity();
  }

  void _close() {
    _prepareReturnFlight();
    unawaited(Navigator.of(context).maybePop());
  }

  void _onInteractionStart(ScaleStartDetails details) {
    _settle.stop();
    _isDragging = !_isZoomed && details.pointerCount == 1;
  }

  void _onInteractionUpdate(ScaleUpdateDetails details) {
    if (!_isDragging) return;
    if (details.pointerCount > 1) {
      _isDragging = false;
      _animate(dragTo: 0);
      return;
    }
    _dragOffset.value += details.focalPointDelta.dy;
  }

  void _onInteractionEnd(ScaleEndDetails details) {
    if (_isDragging) {
      _isDragging = false;
      final offset = _dragOffset.value;
      final velocity = details.velocity.pixelsPerSecond.dy;
      if (offset.abs() > _dismissDistance ||
          (velocity.abs() > _dismissVelocity && velocity.sign == offset.sign)) {
        _close();
        return;
      }
      _animate(dragTo: 0);
      return;
    }
    _updateZoomed();
  }

  Widget _flightShuttle(
    BuildContext flightContext,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext fromHeroContext,
    BuildContext toHeroContext,
  ) {
    final source = widget.sourceBorderRadius;
    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) => ClipRRect(
        borderRadius: BorderRadius.lerp(
          source,
          BorderRadius.zero,
          animation.value,
        )!,
        child: Image.memory(
          widget.bytes,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      ),
    );
  }

  Widget _buildPhoto(BuildContext context) {
    Widget photo = Image.memory(
      widget.bytes,
      fit: widget.aspectRatio == null ? BoxFit.contain : BoxFit.cover,
      gaplessPlayback: true,
      semanticLabel: 'Photo',
      errorBuilder: (context, _, _) => Center(
        child: Text(
          'Picture unavailable',
          style: context.textStyles.bodyMedium?.copyWith(
            color: AppPalette.white.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
    if (widget.heroTag case final tag?) {
      photo = Hero(
        tag: tag,
        flightShuttleBuilder: _flightShuttle,
        child: photo,
      );
    }
    if (widget.aspectRatio case final ratio?) {
      photo = AspectRatio(aspectRatio: ratio, child: photo);
    }
    return Center(child: photo);
  }

  @override
  Widget build(BuildContext context) {
    final routeAnimation = widget.routeAnimation;
    final backdrop = ValueListenableBuilder<double>(
      valueListenable: _dragOffset,
      builder: (_, offset, child) => Opacity(
        opacity: (1 - offset.abs() / _fadeDistance).clamp(0.0, 1.0),
        child: child,
      ),
      child: const ColoredBox(color: AppPalette.gray950),
    );
    final topBar = ValueListenableBuilder<double>(
      valueListenable: _dragOffset,
      builder: (_, offset, child) => IgnorePointer(
        ignoring: offset != 0,
        child: AnimatedOpacity(
          opacity: offset == 0 ? 1 : 0,
          duration: AppMotion.resolveDuration(context, AppMotion.fast),
          child: child,
        ),
      ),
      child: _ChatPictureTopBar(onClose: _close),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope<void>(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) _prepareReturnFlight();
        },
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (routeAnimation == null)
                backdrop
              else
                FadeTransition(opacity: routeAnimation, child: backdrop),
              GestureDetector(
                onDoubleTapDown: (details) =>
                    _doubleTapPosition = details.localPosition,
                onDoubleTap: _toggleZoom,
                child: ValueListenableBuilder<double>(
                  valueListenable: _dragOffset,
                  builder: (_, offset, child) => Transform.translate(
                    offset: Offset(0, offset),
                    child: child,
                  ),
                  child: InteractiveViewer(
                    transformationController: _transformation,
                    maxScale: 5,
                    panEnabled: _isZoomed,
                    onInteractionStart: _onInteractionStart,
                    onInteractionUpdate: _onInteractionUpdate,
                    onInteractionEnd: _onInteractionEnd,
                    child: SizedBox.expand(child: _buildPhoto(context)),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                right: 0,
                child: routeAnimation == null
                    ? topBar
                    : FadeTransition(opacity: routeAnimation, child: topBar),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatPictureTopBar extends StatelessWidget {
  const _ChatPictureTopBar({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scrim = context.colorScheme.scrim;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [scrim.withValues(alpha: 0.55), scrim.withValues(alpha: 0)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.xl,
          ),
          child: Row(
            children: [
              IconButton(
                key: const ValueKey<String>('chat-picture-viewer-close'),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: onClose,
                color: AppPalette.white,
                icon: const AppIcon(AppIcons.close, size: 22),
              ),
              const SizedBox(width: AppSpacing.xs),
              Semantics(
                header: true,
                child: Text(
                  'Photo',
                  style: context.textStyles.titleMedium?.copyWith(
                    color: AppPalette.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
