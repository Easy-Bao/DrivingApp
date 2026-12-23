import 'dart:async';

import 'package:design_system/src/tokens/motion.dart';
import 'package:design_system/src/widgets/iconography/vehicle_picture.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

class AppRideScene extends StatefulWidget {
  const AppRideScene({
    super.key,
    this.vehicleType,
    this.height = 148,
    this.isDriving = false,
  });

  final String? vehicleType;
  final double height;
  final bool isDriving;

  @override
  State<AppRideScene> createState() => _AppRideSceneState();
}

class _AppRideSceneState extends State<AppRideScene>
    with TickerProviderStateMixin {
  static const _aspectRatio = 2150 / 2000;
  static const _vehicleWidthFactor = 0.86;
  static const _defaultVehicle = 'baobao';
  static const _arrivalOffset = 0.42;
  static const _pinDropFactor = 0.16;
  static const _idleLift = 1.5;
  static const _idlePeriod = Duration(milliseconds: 460);

  late final AnimationController _arrival;
  late final AnimationController _idle;
  late final CurvedAnimation _road;
  late final CurvedAnimation _vehicle;
  late final CurvedAnimation _pin;
  late final CurvedAnimation _bob;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _arrival = AnimationController(vsync: this, duration: AppMotion.scene);
    _idle = AnimationController(vsync: this, duration: _idlePeriod);
    _road = CurvedAnimation(
      parent: _arrival,
      curve: const Interval(0, 0.4, curve: AppMotion.easeOut),
    );
    _vehicle = CurvedAnimation(
      parent: _arrival,
      curve: const Interval(0.08, 0.86, curve: AppMotion.easeOut),
    );
    _pin = CurvedAnimation(
      parent: _arrival,
      curve: const Interval(0.5, 1, curve: AppMotion.easeOut),
    );
    _bob = CurvedAnimation(parent: _idle, curve: Curves.easeInOut);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = AppMotion.reduceMotion(context);
    if (reduceMotion) {
      _arrival.value = 1;
    } else if (!_started) {
      unawaited(_arrival.forward());
    }
    _started = true;
    _syncIdle(reduceMotion: reduceMotion);
  }

  @override
  void didUpdateWidget(AppRideScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDriving != widget.isDriving) {
      _syncIdle(reduceMotion: AppMotion.reduceMotion(context));
    }
  }

  void _syncIdle({required bool reduceMotion}) {
    if (widget.isDriving && !reduceMotion) {
      if (!_idle.isAnimating) unawaited(_idle.repeat(reverse: true));
    } else {
      _idle
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _road.dispose();
    _vehicle.dispose();
    _pin.dispose();
    _bob.dispose();
    _idle.dispose();
    _arrival.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.height;
    final width = height * _aspectRatio;
    final vehicleWidth = width * _vehicleWidthFactor;
    final vehicle =
        AppVehiclePicture.of(widget.vehicleType, width: vehicleWidth) ??
        AppVehiclePicture.of(_defaultVehicle, width: vehicleWidth)!;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: FadeTransition(
                  opacity: _road,
                  child: const _ScenePart('ride_road'),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: FadeTransition(
                  opacity: _vehicle,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(_arrivalOffset, 0),
                      end: Offset.zero,
                    ).animate(_vehicle),
                    child: AnimatedBuilder(
                      animation: _bob,
                      builder: (context, child) => Transform.translate(
                        offset: Offset(0, -_idleLift * _bob.value),
                        child: child,
                      ),
                      child: vehicle,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: FadeTransition(
                  opacity: _pin,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, -_pinDropFactor),
                      end: Offset.zero,
                    ).animate(_pin),
                    child: const _ScenePart('ride_pin'),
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

class const _ScenePart(this._asset) extends StatelessWidget {
  final String _asset;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/illustrations/$_asset.svg',
    package: 'design_system',
    excludeFromSemantics: true,
  );
}
