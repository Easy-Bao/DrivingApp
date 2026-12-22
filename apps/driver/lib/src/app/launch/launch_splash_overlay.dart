import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/brand/brand_mark.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

class LaunchSplashOverlay extends StatefulWidget {
  const LaunchSplashOverlay({
    super.key,
    required this.composition,
    required this.onFinished,
  });

  final LottieComposition composition;
  final VoidCallback onFinished;

  @override
  State<LaunchSplashOverlay> createState() => _LaunchSplashOverlayState();
}

class _LaunchSplashOverlayState extends State<LaunchSplashOverlay>
    with TickerProviderStateMixin {
  static const Duration _exitDuration = Duration(milliseconds: 280);
  static const SystemUiOverlayStyle _overlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );

  late final AnimationController _ride;
  late final AnimationController _exit;
  late final Animation<double> _progress;
  late final Animation<double> _fade;
  late final double _exitAt;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final composition = widget.composition;
    final rideStart = composition.rideStart;
    final span = 1 - rideStart;
    _exitAt = span <= 0
        ? 0
        : ((composition.exitPoint - rideStart) / span).clamp(0, 1);
    _ride = AnimationController(
      vsync: this,
      duration: composition.duration * span,
    )..addListener(_onRideTick);
    _progress = _ride.drive(Tween<double>(begin: rideStart, end: 1));
    _exit = AnimationController(vsync: this, duration: _exitDuration);
    _fade = _exit.drive(
      Tween<double>(
        begin: 1,
        end: 0,
      ).chain(CurveTween(curve: AppMotion.easeOut)),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduceMotion(context)) {
      unawaited(_fadeOut());
    } else {
      unawaited(_ride.forward());
    }
  }

  void _onRideTick() {
    if (_exit.isAnimating || _exit.isCompleted) return;
    if (_ride.value >= _exitAt) unawaited(_fadeOut());
  }

  Future<void> _fadeOut() async {
    try {
      await _exit.forward().orCancel;
    } on TickerCanceled {
      return;
    }
    if (mounted) widget.onFinished();
  }

  @override
  void dispose() {
    _ride.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _overlayStyle,
      child: AnimatedBuilder(
        animation: _exit,
        builder: (context, child) => IgnorePointer(
          ignoring: _exit.isAnimating,
          child: FadeTransition(opacity: _fade, child: child),
        ),
        child: Semantics(
          label: 'EasyRide Driver',
          child: ColoredBox(
            color: brandSplashBackground,
            child: Center(
              child: SizedBox.square(
                dimension: brandMarkCanvasSize,
                child: Lottie(
                  composition: widget.composition,
                  controller: _progress,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
