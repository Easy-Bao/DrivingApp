import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

int? remainingCountdownSeconds(DateTime? expiry, DateTime now) {
  return expiry?.difference(now).inSeconds.clamp(0, 3599);
}

class const IncomingRequestCountdownBadge({
  super.key,
  required this.clock,
  required this.expiry,
}) extends StatelessWidget {
  static const Set<int> _announcedSeconds = {10, 5};

  final ValueListenable<DateTime> clock;
  final DateTime? expiry;

  @override
  Widget build(BuildContext context) {
    final expiry = this.expiry;
    if (expiry == null) return const SizedBox.shrink();

    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return ValueListenableBuilder<DateTime>(
      valueListenable: clock,
      builder: (context, now, _) {
        final seconds = remainingCountdownSeconds(expiry, now) ?? 0;
        final isUrgent = seconds <= 10;
        return Semantics(
          liveRegion: _announcedSeconds.contains(seconds),
          label: '$seconds seconds remaining',
          excludeSemantics: true,
          child: AnimatedContainer(
            duration: AppMotion.resolveDuration(context, AppMotion.fast),
            curve: AppMotion.easeOut,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: isUrgent
                  ? colorScheme.error
                  : colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  AppIcons.clock,
                  size: 18,
                  color: isUrgent ? colorScheme.onError : colorScheme.onSurface,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '${seconds}s',
                  style: textStyles.titleMedium?.tabular.copyWith(
                    color: isUrgent
                        ? colorScheme.onError
                        : colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class const IncomingRequestTimeBar({
  super.key,
  required this.clock,
  required this.expiry,
  required this.window,
}) extends StatelessWidget {
  final ValueListenable<DateTime> clock;
  final DateTime? expiry;
  final Duration? window;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final expiry = this.expiry;
    final window = this.window;
    if (expiry == null || window == null || window <= Duration.zero) {
      return Divider(
        height: 1,
        thickness: 1,
        color: colorScheme.outlineVariant.withValues(alpha: 0.7),
      );
    }
    return ExcludeSemantics(
      child: ValueListenableBuilder<DateTime>(
        valueListenable: clock,
        builder: (context, now, _) {
          final remaining = expiry.difference(now);
          final fraction = (remaining.inMilliseconds / window.inMilliseconds)
              .clamp(0.0, 1.0);
          final isUrgent = remaining.inSeconds <= 10;
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(end: fraction),
            duration: AppMotion.resolveDuration(
              context,
              const Duration(seconds: 1),
            ),
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 4,
              backgroundColor: colorScheme.outlineVariant.withValues(
                alpha: 0.5,
              ),
              color: isUrgent ? colorScheme.error : colorScheme.primary,
            ),
          );
        },
      ),
    );
  }
}
