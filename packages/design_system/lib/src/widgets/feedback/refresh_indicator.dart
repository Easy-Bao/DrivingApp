import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/motion.dart';
import 'package:design_system/src/tokens/shadow.dart';
import 'package:design_system/src/widgets/iconography/app_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Pull to refresh with a bao bao that fills with color from top to bottom.
///
/// It is fully colored exactly when letting go starts the refresh. The page
/// stays still from the moment the badge is out until the finger lifts.
///
/// It fills the space it is given, so a pull never lays out or paints the rest
/// of the screen again.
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

  final _Pull _finger = _Pull();
  late ScrollBehavior _scrollBehavior;

  bool _skipsNextScroll = false;
  bool _isVisible = false;
  bool _isRefreshing = false;
  int _hideVersion = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final behavior = ScrollConfiguration.of(context);
    _scrollBehavior = behavior.copyWith(
      physics: _HoldPagePhysics(
        _finger,
        parent: behavior.getScrollPhysics(context),
      ),
    );
  }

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
        _hideVersion++;
        _finger.start();
        _skipsNextScroll = true;
        _pull.value = 0;
        _leave.value = 0;
        _drive.reset();
        setState(() {
          _isRefreshing = false;
          _isVisible = true;
        });
      case RefreshIndicatorStatus.snap:
        _hideVersion++;
        _finger.end();
        unawaited(
          _pull.animateTo(
            1,
            duration: AppMotion.fast,
            curve: AppMotion.easeOut,
          ),
        );
      case RefreshIndicatorStatus.done:
        final hideVersion = ++_hideVersion;
        setState(() => _isRefreshing = false);
        unawaited(
          _leave.forward(from: 0).then((_) {
            if (hideVersion == _hideVersion) _hide();
          }),
        );
      case RefreshIndicatorStatus.canceled:
        _finger.end();
        _leave.value = 0;
        if (_pull.value == 0) {
          _hide();
          return;
        }
        final hideVersion = ++_hideVersion;
        unawaited(
          _pull
              .animateTo(0, duration: AppMotion.fast, curve: AppMotion.easeOut)
              .then((_) {
                if (hideVersion == _hideVersion) _hide();
              }),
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
    _pull.value = 0;
    _leave.value = 0;
    setState(() {
      _isRefreshing = false;
      _isVisible = false;
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (_skipsNextScroll) {
      _skipsNextScroll = false;
      return false;
    }
    if (!_finger.isActive ||
        !defaultScrollNotificationPredicate(notification)) {
      return false;
    }
    final delta = switch (notification) {
      ScrollUpdateNotification(:final scrollDelta?) => scrollDelta,
      OverscrollNotification(:final overscroll) => overscroll,
      _ => 0.0,
    };
    final viewport = notification.metrics.viewportDimension;
    if (delta == 0 || viewport <= 0) return false;
    _finger.offset -= delta;
    final pull = _finger.offset / (viewport * _triggerExtent);
    if (pull >= AppRefreshBadge._fillStart) _finger.isLocked = true;
    _pull.value = pull.clamp(0.0, 1.0);
    return false;
  }

  bool _onOverscrollEffect(OverscrollIndicatorNotification notification) {
    if (notification.depth != 0 || !_finger.isActive) return false;
    if (!notification.leading && !_finger.holdsPage) return false;
    notification.disallowIndicator();
    return true;
  }

  Future<void> _refresh() {
    setState(() => _isRefreshing = true);
    if (!AppMotion.reduceMotion(context)) unawaited(_drive.repeat());
    return widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: RepaintBoundary(
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: NotificationListener<OverscrollIndicatorNotification>(
                  onNotification: _onOverscrollEffect,
                  child: RefreshIndicator.noSpinner(
                    onRefresh: _refresh,
                    onStatusChange: _onStatusChange,
                    child: ScrollConfiguration(
                      behavior: _scrollBehavior,
                      child: widget.child,
                    ),
                  ),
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
                              opacity:
                                  1 - AppMotion.easeOut.transform(_leave.value),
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
          ),
        ),
      ),
    );
  }
}

class _Pull {
  bool isActive = false;
  bool isLocked = false;
  double offset = 0;

  bool get holdsPage => isActive && (isLocked || offset > 0);

  void start() {
    isActive = true;
    isLocked = false;
    offset = 0;
  }

  void end() {
    isActive = false;
    isLocked = false;
  }
}

/// Gives upward finger movement back to the pull before the page can scroll.
class _HoldPagePhysics extends ScrollPhysics {
  const _HoldPagePhysics(this.pull, {super.parent});

  final _Pull pull;

  @override
  _HoldPagePhysics applyTo(ScrollPhysics? ancestor) =>
      _HoldPagePhysics(pull, parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (offset >= 0 ||
        !pull.holdsPage ||
        position is! ScrollPosition ||
        position.axisDirection != AxisDirection.down) {
      return super.applyPhysicsToUserOffset(position, offset);
    }
    final bounce = position.minScrollExtent - position.pixels;
    final upward = -offset - bounce;
    final held = pull.isLocked
        ? upward
        : math.min(upward, pull.offset - bounce);
    if (bounce < 0 || held <= 0) {
      return super.applyPhysicsToUserOffset(position, offset);
    }
    position.didOverscrollBy(held);
    final rest = offset + held;
    return rest == 0 ? 0 : super.applyPhysicsToUserOffset(position, rest);
  }

  /// Letting go never flings the page while it is held.
  @override
  Tolerance toleranceFor(ScrollMetrics metrics) => pull.holdsPage
      ? const Tolerance(velocity: double.infinity)
      : super.toleranceFor(metrics);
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

  static Widget _picture(String name) =>
      AppSvg('refresh/$name', isCached: true);
}

class const _FillClipper(this.fraction) extends CustomClipper<Rect> {
  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width, size.height * fraction);

  @override
  bool shouldReclip(_FillClipper oldClipper) => oldClipper.fraction != fraction;
}
