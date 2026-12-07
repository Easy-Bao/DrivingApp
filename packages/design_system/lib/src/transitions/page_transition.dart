import 'package:go_transitions/go_transitions.dart';
import 'package:material_ui/material_ui.dart';

// ignore: prefer_const_constructors_in_immutables
class CustomPageTransition extends GoTransition {
  final bool fromRight;

  CustomPageTransition({this.fromRight = true, super.settings, super.child})
    : super(
        builder: (route, context, animation, secondaryAnimation, child) =>
            buildHorizontalPushTransition(
              context,
              animation,
              secondaryAnimation,
              child,
              fromRight: fromRight,
            ),
      );
}

// The transition builder runs on every route rebuild. Keeping one curved
// animation per parent prevents adding unremoved listeners on repeated builds.
final Expando<CurvedAnimation> _routeTransitionCurves = Expando(
  'design_system.route_transition_curves',
);

Animation<double> cachedRouteTransitionCurve(Animation<double> parent) =>
    _routeTransitionCurves[parent] ??= CurvedAnimation(
      parent: parent,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

Widget buildHorizontalPushTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child, {
  bool fromRight = true,
}) {
  if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
    return child;
  }
  final horizontalDirection = fromRight ? 1.0 : -1.0;
  final primarySlide = Tween<Offset>(
    begin: Offset(horizontalDirection, 0.0),
    end: Offset.zero,
  ).animate(cachedRouteTransitionCurve(animation));
  final secondarySlide = Tween<Offset>(
    begin: Offset.zero,
    end: Offset(-0.3 * horizontalDirection, 0.0),
  ).animate(cachedRouteTransitionCurve(secondaryAnimation));
  return SlideTransition(
    position: secondarySlide,
    child: SlideTransition(
      position: primarySlide,
      child: _ShadowWhileMoving(
        animation: animation,
        horizontalDirection: horizontalDirection,
        child: child,
      ),
    ),
  );
}

/// Draws the edge shadow only while the page slides, so a settled page does
/// not keep a blurred shadow behind its whole area.
class _ShadowWhileMoving extends StatefulWidget {
  const _ShadowWhileMoving({
    required this.animation,
    required this.horizontalDirection,
    required this.child,
  });

  final Animation<double> animation;
  final double horizontalDirection;
  final Widget child;

  @override
  State<_ShadowWhileMoving> createState() => _ShadowWhileMovingState();
}

class _ShadowWhileMovingState extends State<_ShadowWhileMoving> {
  late bool _moving = _isMoving(widget.animation.status);

  static bool _isMoving(AnimationStatus status) =>
      status == AnimationStatus.forward || status == AnimationStatus.reverse;

  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_onStatus);
  }

  @override
  void didUpdateWidget(_ShadowWhileMoving oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      oldWidget.animation.removeStatusListener(_onStatus);
      widget.animation.addStatusListener(_onStatus);
      _moving = _isMoving(widget.animation.status);
    }
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    final moving = _isMoving(status);
    if (moving != _moving) setState(() => _moving = moving);
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: _moving
            ? [
                BoxShadow(
                  color: Theme.of(context).colorScheme.shadow
                      .withValues(alpha: 0.08),
                  blurRadius: 16,
                  spreadRadius: -4,
                  offset: Offset(-8 * widget.horizontalDirection, 0.0),
                ),
              ]
            : null,
      ),
      child: widget.child,
    );
  }
}
