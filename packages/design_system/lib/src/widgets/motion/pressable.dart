import 'dart:async';

import 'package:design_system/src/tokens/motion.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:material_ui/material_ui.dart';

/// Applies subtle, interruptible scale feedback on pointer down without
/// interfering with gesture arenas or quiet-interaction splash policies.
class AppPressable extends StatefulWidget {
  const AppPressable({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = AppMotion.pressScale,
    this.alignment = Alignment.center,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;
  final Alignment alignment;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  late Animation<double> _scale;
  bool _reduceMotion = false;
  Offset? _pressOrigin;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.press,
      reverseDuration: const Duration(milliseconds: 110),
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.easeOut,
      reverseCurve: AppMotion.easeOutReverse,
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: widget.pressedScale,
    ).animate(_curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = AppMotion.reduceMotion(context);
    if (_reduceMotion && (_controller.value != 0 || _controller.isAnimating)) {
      _controller.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant AppPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pressedScale != widget.pressedScale) {
      _scale = Tween<double>(
        begin: 1.0,
        end: widget.pressedScale,
      ).animate(_curve);
    }
    if (!widget.enabled &&
        (_controller.value != 0 || _controller.isAnimating)) {
      if (_reduceMotion) {
        _controller.value = 0;
      } else {
        unawaited(_controller.reverse());
      }
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _pressDown(PointerDownEvent event) {
    if (!widget.enabled || _reduceMotion) return;
    _pressOrigin = event.position;
    unawaited(_controller.forward());
  }

  void _trackMove(PointerMoveEvent event) {
    final origin = _pressOrigin;
    if (origin == null) return;
    final slop =
        MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? kTouchSlop;
    if ((event.position - origin).distance > slop) _release();
  }

  void _release() {
    _pressOrigin = null;
    if (_controller.value == 0 && !_controller.isAnimating) return;
    if (_reduceMotion) {
      _controller.value = 0;
      return;
    }
    unawaited(_controller.reverse());
  }

  @override
  Widget build(BuildContext context) {
    final isActive = widget.enabled && !_reduceMotion;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: isActive ? _pressDown : null,
      onPointerMove: isActive ? _trackMove : null,
      onPointerUp: isActive ? (_) => _release() : null,
      onPointerCancel: isActive ? (_) => _release() : null,
      child: ScaleTransition(
        scale: _scale,
        alignment: widget.alignment,
        child: widget.child,
      ),
    );
  }
}

/// Subtle one-shot opacity and scale entrance for milestone badges and
/// celebratory confirmation views. Skips motion when reduced motion is active.
class AppEntranceTransition extends StatefulWidget {
  const AppEntranceTransition({
    super.key,
    required this.child,
    this.duration = AppMotion.standard,
    this.beginScale = AppMotion.subtleScale,
    this.alignment = Alignment.center,
  });

  final Widget child;
  final Duration duration;
  final double beginScale;
  final Alignment alignment;

  @override
  State<AppEntranceTransition> createState() => _AppEntranceTransitionState();
}

class _AppEntranceTransitionState extends State<AppEntranceTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  late Animation<double> _scale;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _curve = CurvedAnimation(parent: _controller, curve: AppMotion.easeOut);
    _scale = Tween<double>(begin: widget.beginScale, end: 1.0).animate(_curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = AppMotion.reduceMotion(context);
    if (!_initialized) {
      _initialized = true;
      if (reduceMotion) {
        _controller.value = 1.0;
      } else {
        unawaited(_controller.forward());
      }
    } else if (reduceMotion && _controller.value != 1.0) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant AppEntranceTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.beginScale != widget.beginScale) {
      _scale = Tween<double>(
        begin: widget.beginScale,
        end: 1.0,
      ).animate(_curve);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: ScaleTransition(
        scale: _scale,
        alignment: widget.alignment,
        child: widget.child,
      ),
    );
  }
}
