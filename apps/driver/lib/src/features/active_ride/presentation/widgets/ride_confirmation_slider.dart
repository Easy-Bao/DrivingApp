import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

class const RideConfirmationSlider({
  super.key,
  required this.progress,
  required this.label,
  required this.releaseLabel,
  required this.processingLabel,
  required this.hint,
  required this.isProcessing,
  this.enabled = true,
  required this.onProgressChanged,
  required this.onConfirmed,
}) extends StatefulWidget {
  static const double thumbSize = 52;
  static const double confirmationThreshold = 0.85;
  static const double _flingVelocityThreshold = 500;
  static const double _flingMinProgress = 0.65;

  final double progress;
  final String label;
  final String releaseLabel;
  final String processingLabel;
  final String hint;
  final bool isProcessing;
  final bool enabled;
  final ValueChanged<double> onProgressChanged;
  final VoidCallback onConfirmed;

  @override
  State<RideConfirmationSlider> createState() => _RideConfirmationSliderState();
}

class _RideConfirmationSliderState extends State<RideConfirmationSlider>
    with SingleTickerProviderStateMixin {
  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;
  double? _dragProgress;
  bool _crossedThreshold = false;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
    )..addListener(_handleSnapTick);
  }

  @override
  void dispose() {
    _snapController
      ..removeListener(_handleSnapTick)
      ..dispose();
    super.dispose();
  }

  void _handleSnapTick() {
    final animation = _snapAnimation;
    if (animation == null || !mounted) return;
    setState(() => _dragProgress = animation.value);
    if (_snapController.isCompleted) {
      final settled = animation.value;
      _snapAnimation = null;
      _dragProgress = null;
      widget.onProgressChanged(settled);
    }
  }

  void _cancelSnapAnimation() {
    _snapController.stop();
    _snapAnimation = null;
    if (_dragProgress != null) {
      setState(() => _dragProgress = null);
    }
  }

  void _animateTo(double from, double target) {
    _snapController.stop();
    if (AppMotion.reduceMotion(context) || (from - target).abs() < 0.001) {
      setState(() => _dragProgress = null);
      widget.onProgressChanged(target);
      return;
    }
    _snapAnimation = Tween<double>(begin: from, end: target).animate(
      CurvedAnimation(parent: _snapController, curve: AppMotion.easeOut),
    );
    _dragProgress = from;
    unawaited(_snapController.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_dragProgress ?? widget.progress)
        .clamp(0.0, 1.0)
        .toDouble();
    final isPastThreshold =
        progress >= RideConfirmationSlider.confirmationThreshold;
    final labelOpacity = widget.isProcessing || isPastThreshold
        ? 1.0
        : (1.0 - progress * 0.65).clamp(0.35, 1.0);

    return SizedBox(
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final travel =
              (constraints.maxWidth - RideConfirmationSlider.thumbSize)
                  .clamp(0.0, double.infinity)
                  .toDouble();
          final canInteract =
              widget.enabled && !widget.isProcessing && travel > 0;
          final colors = context.colorScheme;
          const visualThumbSize = RideConfirmationSlider.thumbSize - 4;
          final fillWidth =
              RideConfirmationSlider.thumbSize + travel * progress;

          return Container(
            key: const ValueKey<String>('ride-confirmation-slider'),
            height: RideConfirmationSlider.thumbSize,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.85),
              ),
            ),
            child: Stack(
              children: [
                if (progress > 0)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: fillWidth,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                    ),
                  ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal:
                          RideConfirmationSlider.thumbSize + AppSpacing.sm,
                    ),
                    child: ExcludeSemantics(
                      child: Opacity(
                        opacity: labelOpacity,
                        child: Text(
                          widget.isProcessing
                              ? widget.processingLabel
                              : isPastThreshold
                              ? widget.releaseLabel
                              : widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: context.textStyles.labelLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: travel * progress,
                  top: 0,
                  bottom: 0,
                  child: Semantics(
                    slider: true,
                    label: widget.label,
                    value: widget.isProcessing
                        ? widget.processingLabel
                        : '${(progress * 100).round()} percent',
                    increasedValue: canInteract
                        ? '${((progress + 0.1).clamp(0.0, 1.0) * 100).round()} percent'
                        : null,
                    decreasedValue: canInteract
                        ? '${((progress - 0.1).clamp(0.0, 1.0) * 100).round()} percent'
                        : null,
                    hint: widget.hint,
                    enabled: canInteract,
                    // A screen reader double tap confirms at once instead of
                    // stepping the slider across nine increments.
                    onTap: canInteract
                        ? () {
                            _cancelSnapAnimation();
                            widget.onProgressChanged(1);
                            widget.onConfirmed();
                          }
                        : null,
                    onIncrease: canInteract
                        ? () {
                            _cancelSnapAnimation();
                            final nextProgress = (progress + 0.1)
                                .clamp(0.0, 1.0)
                                .toDouble();
                            widget.onProgressChanged(nextProgress);
                            if (nextProgress >=
                                RideConfirmationSlider.confirmationThreshold) {
                              widget.onConfirmed();
                            }
                          }
                        : null,
                    onDecrease: canInteract
                        ? () {
                            _cancelSnapAnimation();
                            widget.onProgressChanged(
                              (progress - 0.1).clamp(0.0, 1.0).toDouble(),
                            );
                          }
                        : null,
                    child: GestureDetector(
                      onHorizontalDragStart: canInteract
                          ? (_) {
                              _snapController.stop();
                              _snapAnimation = null;
                              _dragProgress = progress;
                              _crossedThreshold =
                                  progress >=
                                  RideConfirmationSlider.confirmationThreshold;
                            }
                          : null,
                      onHorizontalDragUpdate: canInteract
                          ? (details) {
                              final nextProgress =
                                  ((_dragProgress ?? progress) +
                                          details.delta.dx / travel)
                                      .clamp(0.0, 1.0)
                                      .toDouble();
                              final nowCrossed =
                                  nextProgress >=
                                  RideConfirmationSlider.confirmationThreshold;
                              if (nowCrossed && !_crossedThreshold) {
                                unawaited(HapticFeedback.mediumImpact());
                              }
                              _crossedThreshold = nowCrossed;
                              setState(() => _dragProgress = nextProgress);
                              widget.onProgressChanged(nextProgress);
                            }
                          : null,
                      onHorizontalDragEnd: canInteract
                          ? (details) {
                              final finalProgress = _dragProgress ?? progress;
                              final velocity = details.primaryVelocity ?? 0;
                              final confirmedByVelocity =
                                  velocity >=
                                      RideConfirmationSlider
                                          ._flingVelocityThreshold &&
                                  finalProgress >=
                                      RideConfirmationSlider._flingMinProgress;
                              _crossedThreshold = false;
                              if (finalProgress >=
                                      RideConfirmationSlider
                                          .confirmationThreshold ||
                                  confirmedByVelocity) {
                                setState(() => _dragProgress = null);
                                widget.onProgressChanged(1.0);
                                widget.onConfirmed();
                              } else {
                                _animateTo(finalProgress, 0.0);
                              }
                            }
                          : null,
                      onHorizontalDragCancel: canInteract
                          ? () {
                              final currentProgress = _dragProgress ?? progress;
                              _crossedThreshold = false;
                              _animateTo(currentProgress, 0.0);
                            }
                          : null,
                      child: SizedBox(
                        width: RideConfirmationSlider.thumbSize,
                        child: Center(
                          child: Container(
                            width: visualThumbSize,
                            height: visualThumbSize,
                            decoration: BoxDecoration(
                              color: colors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: widget.isProcessing
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: colors.onPrimary,
                                      ),
                                    )
                                  : Icon(
                                      LucideIcons.chevron_right,
                                      color: colors.onPrimary,
                                      size: 20,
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
          );
        },
      ),
    );
  }
}
