import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/brand/brand_mark.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

class WelcomeOverlay extends StatefulWidget {
  const WelcomeOverlay({
    super.key,
    required this.visible,
    required this.mark,
    required this.onDismiss,
    required this.onSignUp,
  });

  final bool visible;
  final LottieComposition? mark;
  final VoidCallback onDismiss;
  final VoidCallback onSignUp;

  @override
  State<WelcomeOverlay> createState() => _WelcomeOverlayState();
}

class _WelcomeOverlayState extends State<WelcomeOverlay>
    with TickerProviderStateMixin {
  static const double _markSize = 132;

  late final AnimationController _sheet;
  late final CurvedAnimation _slide;
  late final AnimationController _mark;
  late final Animation<double> _markProgress;

  @override
  void initState() {
    super.initState();
    _sheet = AnimationController(vsync: this, duration: AppMotion.sheet);
    _slide = CurvedAnimation(
      parent: _sheet,
      curve: AppMotion.drawer,
      reverseCurve: AppMotion.drawerReverse,
    );
    final mark = widget.mark;
    final idleEnd = mark?.idleEnd ?? 1;
    _mark = AnimationController(
      vsync: this,
      duration: (mark?.duration ?? Duration.zero) * idleEnd,
    );
    _markProgress = _mark.drive(Tween<double>(begin: 0, end: idleEnd));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.visible && _sheet.isDismissed) unawaited(_show());
  }

  @override
  void didUpdateWidget(WelcomeOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible == oldWidget.visible) return;
    if (widget.visible) {
      unawaited(_show());
    } else {
      unawaited(_sheet.reverse());
    }
  }

  Future<void> _show() async {
    if (AppMotion.reduceMotion(context)) {
      _mark.value = 1;
      _sheet.value = 1;
      return;
    }
    _mark.value = 0;
    try {
      await _sheet.forward().orCancel;
    } on TickerCanceled {
      return;
    }
    if (mounted && widget.visible) unawaited(_mark.forward());
  }

  @override
  void dispose() {
    _slide.dispose();
    _sheet.dispose();
    _mark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _sheet,
      builder: (context, child) {
        if (_sheet.isDismissed && !widget.visible) {
          return const SizedBox.shrink();
        }
        final colorScheme = context.colorScheme;
        return IgnorePointer(
          ignoring: !widget.visible,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ModalBarrier(
                onDismiss: widget.onDismiss,
                semanticsLabel: 'Close welcome',
                color: colorScheme.scrim.withValues(alpha: 0.4 * _sheet.value),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: FractionalTranslation(
                  translation: Offset(0, 1 - _slide.value),
                  child: child,
                ),
              ),
            ],
          ),
        );
      },
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: 'Drive with EasyRide',
        child: _WelcomeSheet(
          mark: widget.mark,
          markProgress: _markProgress,
          markSize: _markSize,
          onDismiss: widget.onDismiss,
          onSignUp: widget.onSignUp,
        ),
      ),
    );
  }
}

class const _WelcomeSheet({
  required this.mark,
  required this.markProgress,
  required this.markSize,
  required this.onDismiss,
  required this.onSignUp,
}) extends StatelessWidget {
  final LottieComposition? mark;
  final Animation<double> markProgress;
  final double markSize;
  final VoidCallback onDismiss;
  final VoidCallback onSignUp;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final mark = this.mark;
    return Material(
      key: const ValueKey<String>('welcome-sheet'),
      color: colorScheme.surfaceContainerLowest,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (mark != null)
                    ExcludeSemantics(
                      child: Center(
                        child: SizedBox.square(
                          dimension: markSize,
                          child: Lottie(
                            composition: mark,
                            controller: markProgress,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  Semantics(
                    header: true,
                    child: Text(
                      'Drive with EasyRide',
                      textAlign: TextAlign.center,
                      style: textStyles.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Earn on your own schedule. Create a driver account, '
                    'or sign in if you already drive with us.',
                    textAlign: TextAlign.center,
                    style: textStyles.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(
                    key: const ValueKey<String>('welcome-become-driver'),
                    onPressed: onSignUp,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppSize.controlHeight),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      enableFeedback: false,
                      splashFactory: NoSplash.splashFactory,
                    ),
                    child: const Text('Become a driver'),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(
                    key: const ValueKey<String>('welcome-sign-in'),
                    onPressed: onDismiss,
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                        AppSize.minimumTouchTarget,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      enableFeedback: false,
                      splashFactory: NoSplash.splashFactory,
                    ),
                    child: const Text('I have an account'),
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
