import 'dart:async';

import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/motion.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:material_ui/material_ui.dart';

class const AppChatMessageTransition({
  super.key,
  required this.child,
  required this.animate,
  required this.isOutgoing,
  this.duration = defaultDuration,
}) extends StatefulWidget {
  static const defaultDuration = AppMotion.medium;

  final Widget child;
  final bool animate;
  final bool isOutgoing;
  final Duration duration;

  @override
  State<AppChatMessageTransition> createState() =>
      _AppChatMessageTransitionState();
}

class _AppChatMessageTransitionState extends State<AppChatMessageTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  late final Animation<Offset> _position;
  late final Animation<double> _scale;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _curve = CurvedAnimation(parent: _controller, curve: AppMotion.easeOut);
    final horizontalOffset = widget.isOutgoing ? 0.1 : -0.1;
    _position = Tween<Offset>(
      begin: Offset(horizontalOffset, 0.12),
      end: Offset.zero,
    ).animate(_curve);
    _scale = Tween<double>(begin: AppMotion.enterScale, end: 1).animate(_curve);
    if (!widget.animate) {
      _controller.value = 1;
      _hasStarted = true;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = AppMotion.reduceMotion(context);
    if (!_hasStarted) {
      _hasStarted = true;
      if (disableAnimations) {
        _controller.value = 1;
      } else {
        unawaited(_controller.forward());
      }
    } else if (disableAnimations && _controller.isAnimating) {
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant AppChatMessageTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.animate && !oldWidget.animate) {
      if (AppMotion.reduceMotion(context)) {
        _controller.value = 1;
      } else {
        unawaited(_controller.forward(from: 0));
      }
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
    if (AppMotion.reduceMotion(context)) {
      return widget.child;
    }
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: _position,
        child: ScaleTransition(
          scale: _scale,
          alignment: widget.isOutgoing
              ? Alignment.bottomRight
              : Alignment.bottomLeft,
          child: widget.child,
        ),
      ),
    );
  }
}

class const AppChatTypingIndicator({
  super.key,
  required this.bubbleColor,
  required this.dotColor,
  required this.semanticLabel,
  this.borderRadius = _defaultBubbleRadius,
}) extends StatefulWidget {
  static const _defaultBubbleRadius = BorderRadius.only(
    topLeft: Radius.circular(AppRadius.xl),
    topRight: Radius.circular(AppRadius.xl),
    bottomLeft: Radius.circular(AppSpacing.xs),
    bottomRight: Radius.circular(AppRadius.xl),
  );

  final Color bubbleColor;
  final Color dotColor;
  final String semanticLabel;
  final BorderRadius borderRadius;

  @override
  State<AppChatTypingIndicator> createState() => _AppChatTypingIndicatorState();
}

class _AppChatTypingIndicatorState extends State<AppChatTypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = AppMotion.reduceMotion(context);
    if (disableAnimations && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    } else if (!disableAnimations && !_controller.isAnimating) {
      unawaited(_controller.repeat());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      child: RepaintBoundary(
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: widget.bubbleColor,
              borderRadius: widget.borderRadius,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = 0; index < 3; index++)
                  _buildDot(index, disableAnimations: disableAnimations),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDot(int index, {required bool disableAnimations}) {
    if (disableAnimations) {
      return Padding(
        key: ValueKey<String>('app-chat-typing-dot-$index'),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: SizedBox(
          width: 6,
          height: 6,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: widget.dotColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final phase = (_controller.value + index * 0.18) % 1;
        final triangle = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
        final pulse = AppMotion.easeInOut.transform(triangle);
        final color =
            Color.lerp(
              widget.dotColor.withValues(alpha: 0.45),
              widget.dotColor,
              pulse,
            ) ??
            widget.dotColor;

        return Transform.translate(
          key: ValueKey<String>('app-chat-typing-dot-$index'),
          offset: Offset(0, -3 * pulse),
          child: Transform.scale(
            scale: 0.78 + 0.3 * pulse,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: SizedBox(
                width: 6,
                height: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class const AppChatDeliveryIndicator({
  super.key,
  required this.isSending,
  required this.isDelivered,
  required this.isFailed,
  required this.color,
  this.isSeen,
  this.canRetry = true,
  this.size = 13,
}) extends StatelessWidget {
  final bool isSending;
  final bool isDelivered;
  final bool isFailed;
  final Color color;
  final bool? isSeen;
  final bool canRetry;
  final double size;

  @override
  Widget build(BuildContext context) {
    final effectiveSeen = isSeen ?? isDelivered;
    final (icon, label) = switch ((
      isSending,
      isFailed,
      effectiveSeen,
      isDelivered,
    )) {
      (true, _, _, _) => (AppIcons.clock, 'Sending'),
      (_, true, _, _) => (
        canRetry ? AppIcons.refresh : AppIcons.alertCircle,
        'Not delivered',
      ),
      (_, _, true, _) => (AppIcons.checkDouble, 'Seen'),
      (_, _, false, true) => (AppIcons.checkDouble, 'Delivered'),
      _ => (AppIcons.check, 'Sent'),
    };

    return Semantics(
      label: label,
      liveRegion: isFailed,
      child: AnimatedSwitcher(
        duration: AppMotion.resolveDuration(context, AppMotion.medium),
        switchInCurve: AppMotion.easeOut,
        switchOutCurve: AppMotion.easeOutReverse,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: AppMotion.enterScale,
              end: 1.0,
            ).animate(animation),
            child: child,
          ),
        ),
        child: AppIcon(
          icon,
          key: ValueKey<IconData>(icon),
          size: size,
          color: color,
        ),
      ),
    );
  }
}
