import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class AvailabilityCard extends StatelessWidget {
  const AvailabilityCard({
    super.key,
    required this.isOnline,
    required this.isToggling,
    required this.hasActiveRide,
    required this.statusPulse,
    required this.onChanged,
    this.offlineMessage,
    this.offlineActionLabel,
    this.onOfflineAction,
  });

  final bool isOnline;
  final bool isToggling;
  final bool hasActiveRide;
  final Animation<double> statusPulse;
  final ValueChanged<bool>? onChanged;
  final String? offlineMessage;
  final String? offlineActionLabel;
  final VoidCallback? onOfflineAction;

  @override
  Widget build(BuildContext context) {
    final blocksGoingOffline = isOnline && hasActiveRide;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.pagePadding),
      child: AnimatedContainer(
        duration: AppMotion.resolveDuration(context, AppMotion.medium),
        curve: AppMotion.easeOut,
        decoration: BoxDecoration(
          color: context.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: context.colorScheme.outlineVariant),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: hasActiveRide ? AppSpacing.sm : AppSpacing.lg,
        ),
        child: Row(
          children: [
            Expanded(
              child: hasActiveRide
                  ? Row(
                      children: [
                        _StatusPill(isOnline: isOnline, pulse: statusPulse),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            blocksGoingOffline
                                ? 'Finish your active trip before going offline'
                                : 'Active trip',
                            style: context.textStyles.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: context.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _StatusPill(isOnline: isOnline, pulse: statusPulse),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          isOnline
                              ? 'Available for ride requests nearby'
                              : offlineMessage ??
                                    'Switch online to start receiving rides',
                          style: context.textStyles.bodySmall?.copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (!isOnline &&
                            offlineActionLabel != null &&
                            onOfflineAction != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          TextButton(
                            key: const ValueKey<String>(
                              'driver-availability-offline-action',
                            ),
                            style:
                                AppQuietInteraction.textButtonStyle(
                                  context.colorScheme,
                                ).copyWith(
                                  padding: const WidgetStatePropertyAll(
                                    EdgeInsets.zero,
                                  ),
                                  minimumSize: const WidgetStatePropertyAll(
                                    Size(0, AppSize.minimumTouchTarget),
                                  ),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  alignment: Alignment.centerLeft,
                                ),
                            onPressed: onOfflineAction,
                            child: Text(offlineActionLabel!),
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              width: 64,
              height: AppSize.minimumTouchTarget,
              child: Center(
                child: AnimatedSwitcher(
                  duration: AppMotion.resolveDuration(context, AppMotion.fast),
                  switchInCurve: AppMotion.easeOut,
                  switchOutCurve: AppMotion.easeOutReverse,
                  child: isToggling
                      ? Semantics(
                          key: const ValueKey<bool>(true),
                          label: 'Updating driver availability',
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: isOnline
                                  ? context.semanticColors.online
                                  : context.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : MergeSemantics(
                          key: const ValueKey<bool>(false),
                          child: Semantics(
                            label: 'Driver availability',
                            child: Switch(
                              value: isOnline,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.padded,
                              thumbColor: WidgetStateProperty.resolveWith(
                                (states) =>
                                    states.contains(WidgetState.selected)
                                    ? context.semanticColors.onSuccess
                                    : context.colorScheme.onSurfaceVariant,
                              ),
                              trackColor: WidgetStateProperty.resolveWith(
                                (states) =>
                                    states.contains(WidgetState.selected)
                                    ? context.semanticColors.online
                                    : context
                                          .colorScheme
                                          .surfaceContainerHighest,
                              ),
                              trackOutlineColor:
                                  WidgetStateProperty.resolveWith(
                                    (states) =>
                                        states.contains(WidgetState.selected)
                                        ? Colors.transparent
                                        : context.colorScheme.outline,
                                  ),
                              onChanged: blocksGoingOffline ? null : onChanged,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isOnline, required this.pulse});

  final bool isOnline;
  final Animation<double> pulse;

  @override
  Widget build(BuildContext context) {
    final statusColor = isOnline
        ? context.semanticColors.online
        : context.colorScheme.surfaceContainerHighest;
    final foregroundColor = isOnline
        ? context.semanticColors.onSuccess
        : context.colorScheme.onSurface;

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(begin: statusColor, end: statusColor),
      duration: AppMotion.resolveDuration(context, AppMotion.fast),
      curve: AppMotion.easeOut,
      builder: (context, animatedColor, child) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: animatedColor ?? statusColor,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: child,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The dot pulses for as long as the driver is online, so it fades
          // its own layer without repainting the card.
          ExcludeSemantics(
            child: RepaintBoundary(
              child: FadeTransition(
                opacity: isOnline && !AppMotion.reduceMotion(context)
                    ? pulse.drive(Tween<double>(begin: 0.55, end: 1))
                    : kAlwaysCompleteAnimation,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: isOnline
                        ? context.semanticColors.onSuccess
                        : context.semanticColors.offline,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            isOnline ? 'ONLINE' : 'OFFLINE',
            style: context.textStyles.labelSmall?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
