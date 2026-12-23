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
    final colors = context.colorScheme;
    final blocksGoingOffline = isOnline && hasActiveRide;
    final supportingColor = isOnline
        ? colors.onPrimary.withValues(alpha: 0.76)
        : colors.onSurfaceVariant;
    final message = switch ((isOnline, hasActiveRide)) {
      (true, true) => 'Finish your active trip before going offline',
      (true, false) => 'Available for ride requests nearby',
      (false, true) => 'You still have an active trip',
      (false, false) =>
        offlineMessage ?? 'Switch online to start receiving rides',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.pagePadding),
      child: AnimatedContainer(
        duration: AppMotion.resolveDuration(context, AppMotion.medium),
        curve: AppMotion.easeOut,
        decoration: BoxDecoration(
          color: isOnline ? colors.primary : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StatusTitle(isOnline: isOnline, pulse: statusPulse),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    message,
                    style: context.textStyles.bodyMedium?.copyWith(
                      color: supportingColor,
                    ),
                  ),
                  if (!isOnline &&
                      !hasActiveRide &&
                      offlineActionLabel != null &&
                      onOfflineAction != null)
                    TextButton(
                      key: const ValueKey<String>(
                        'driver-availability-offline-action',
                      ),
                      style: AppQuietInteraction.textButtonStyle(
                        colors,
                        padding: EdgeInsets.zero,
                        alignment: Alignment.centerLeft,
                      ),
                      onPressed: onOfflineAction,
                      child: Text(offlineActionLabel!),
                    ),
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
                                  ? colors.onPrimary
                                  : colors.onSurfaceVariant,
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
                                    : colors.onSurfaceVariant,
                              ),
                              trackColor: WidgetStateProperty.resolveWith(
                                (states) =>
                                    states.contains(WidgetState.selected)
                                    ? context.semanticColors.online
                                    : colors.surface,
                              ),
                              trackOutlineColor:
                                  WidgetStateProperty.resolveWith(
                                    (states) =>
                                        states.contains(WidgetState.selected)
                                        ? Colors.transparent
                                        : colors.outline,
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

class const _StatusTitle({required this.isOnline, required this.pulse})
    extends StatelessWidget {
  final bool isOnline;
  final Animation<double> pulse;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Row(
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
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: isOnline
                      ? context.semanticColors.online
                      : context.semanticColors.offline,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            isOnline ? 'Online' : 'Offline',
            style: context.textStyles.titleLarge?.copyWith(
              color: isOnline ? colors.onPrimary : colors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
