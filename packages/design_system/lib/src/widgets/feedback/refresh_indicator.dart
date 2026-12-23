import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/motion.dart';
import 'package:design_system/src/tokens/shadow.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Pull to refresh with a bao bao that fills with color from top to bottom.
///
/// It is fully colored exactly when letting go starts the refresh.
class const AppRefreshIndicator({
  super.key,
  required this.onRefresh,
  required this.child,
}) extends StatefulWidget {
  final RefreshCallback onRefresh;
  final Widget child;

  @override
  State<AppRefreshIndicator> createState() => _AppRefreshIndicatorState();
}

class _AppRefreshIndicatorState extends State<AppRefreshIndicator>
    with TickerProviderStateMixin {
  static const _triggerExtent = 0.25;
  static const _restingTop = 40.0;

  late final AnimationController _pull = AnimationController(vsync: this);
  late final AnimationController _leave = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
  );
  late final AnimationController _drive = AnimationController(
    vsync: this,
    duration: AppMotion.scene,
  );
  late final Listenable _motion = Listenable.merge([_pull, _leave]);

  double _dragOffset = 0;
  bool _isPulling = false;
  bool _skipsNextScroll = false;
  bool _isVisible = false;
  bool _isRefreshing = false;

  @override
  void dispose() {
    _pull.dispose();
    _leave.dispose();
    _drive.dispose();
    super.dispose();
  }

  void _onStatusChange(RefreshIndicatorStatus? status) {
    switch (status) {
      case RefreshIndicatorStatus.drag:
        _dragOffset = 0;
        _isPulling = true;
        _skipsNextScroll = true;
        _pull.value = 0;
        _leave.value = 0;
        _drive.reset();
        setState(() => _isVisible = true);
      case RefreshIndicatorStatus.snap:
        _isPulling = false;
        unawaited(
          _pull.animateTo(
            1,
            duration: AppMotion.fast,
            curve: AppMotion.easeOut,
          ),
        );
      case RefreshIndicatorStatus.done:
        setState(() => _isRefreshing = false);
        unawaited(_leave.forward(from: 0).then((_) => _hide()));
      case RefreshIndicatorStatus.canceled:
        _isPulling = false;
        unawaited(
          _pull
              .animateTo(0, duration: AppMotion.fast, curve: AppMotion.easeOut)
              .then((_) => _hide()),
        );
      case RefreshIndicatorStatus.armed ||
          RefreshIndicatorStatus.refresh ||
          null:
        break;
    }
  }

  void _hide() {
    if (!mounted) return;
    _drive.reset();
    setState(() => _isVisible = false);
  }

  bool _onScroll(ScrollNotification notification) {
    if (_skipsNextScroll) {
      _skipsNextScroll = false;
      return false;
    }
    if (!_isPulling || !defaultScrollNotificationPredicate(notification)) {
      return false;
    }
    final delta = switch (notification) {
      ScrollUpdateNotification(:final scrollDelta?) => scrollDelta,
      OverscrollNotification(:final overscroll) => overscroll,
      _ => 0.0,
    };
    final viewport = notification.metrics.viewportDimension;
    if (delta == 0 || viewport <= 0) return false;
    _dragOffset -= delta;
    _pull.value = (_dragOffset / (viewport * _triggerExtent)).clamp(0.0, 1.0);
    return false;
  }

  Future<void> _refresh() {
    setState(() => _isRefreshing = true);
    if (!AppMotion.reduceMotion(context)) unawaited(_drive.repeat());
    return widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: RefreshIndicator.noSpinner(
            onRefresh: _refresh,
            onStatusChange: _onStatusChange,
            child: widget.child,
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Offstage(
              offstage: !_isVisible,
              child: Semantics(
                liveRegion: _isRefreshing,
                label: _isRefreshing
                    ? MaterialLocalizations.of(context)
                          .refreshIndicatorSemanticLabel
                    : null,
                child: Center(
                  child: AnimatedBuilder(
                    animation: _motion,
                    builder: (context, _) => Transform.translate(
                      offset: Offset(
                        0,
                        lerpDouble(
                          -AppRefreshBadge.size,
                          _restingTop,
                          Curves.easeOutCubic.transform(_pull.value),
                        )!,
                      ),
                      child: Opacity(
                        opacity: 1 - AppMotion.easeOut.transform(_leave.value),
                        child: Transform.scale(
                          scale: lerpDouble(
                            1,
                            AppMotion.subtleScale,
                            _leave.value,
                          )!,
                          child: AppRefreshBadge(
                            pull: _pull.value,
                            drive: _drive,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The round badge of [AppRefreshIndicator]. A [pull] of 1 is fully colored.
class const AppRefreshBadge({
  super.key,
  required this.pull,
  required this.drive,
}) extends StatelessWidget {
  static const size = 56.0;
  static const _pictureSize = 48.0;
  static const _fillStart = 0.3;
  static const _drawingTop = 0.14;
  static const _drawingBottom = 0.87;

  final double pull;
  final Animation<double> drive;

  double get fill =>
      ((pull - _fillStart) / (1 - _fillStart)).clamp(0.0, 1.0).toDouble();

  @override
  Widget build(BuildContext context) {
    final fill = this.fill;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colorScheme.surfaceContainerLowest,
          shape: BoxShape.circle,
          border: Border.all(color: context.colorScheme.outlineVariant),
          boxShadow: AppShadow.control,
        ),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: SizedBox.square(
              dimension: _pictureSize,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (fill < 1)
                    const _RefreshPicture(
                      ring: 'ring_idle',
                      body: 'bao_bao_idle',
                    ),
                  ClipRect(
                    clipper: _FillClipper(
                      fill == 1
                          ? 1
                          : fill == 0
                          ? 0
                          : lerpDouble(_drawingTop, _drawingBottom, fill)!,
                    ),
                    child: _RefreshPicture(
                      ring: 'ring',
                      body: 'bao_bao',
                      drive: drive,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _RefreshPicture({
  required this.ring,
  required this.body,
  this.drive,
}) extends StatelessWidget {
  static const _bounce = 1.2;

  final String ring;
  final String body;
  final Animation<double>? drive;

  @override
  Widget build(BuildContext context) {
    final drive = this.drive;
    final ringPicture = _picture(ring);
    final bodyPicture = _picture(body);
    if (drive == null) {
      return Stack(fit: StackFit.expand, children: [ringPicture, bodyPicture]);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        RotationTransition(turns: drive, child: ringPicture),
        AnimatedBuilder(
          animation: drive,
          builder: (context, child) => Transform.translate(
            offset: Offset(
              0,
              -_bounce * math.sin(drive.value * 2 * math.pi).abs(),
            ),
            child: child,
          ),
          child: bodyPicture,
        ),
      ],
    );
  }

  static Widget _picture(String name) => SvgPicture.asset(
    'assets/refresh/$name.svg',
    package: 'design_system',
    excludeFromSemantics: true,
  );
}

class const _FillClipper(this.fraction) extends CustomClipper<Rect> {
  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width, size.height * fraction);

  @override
  bool shouldReclip(_FillClipper oldClipper) => oldClipper.fraction != fraction;
}
