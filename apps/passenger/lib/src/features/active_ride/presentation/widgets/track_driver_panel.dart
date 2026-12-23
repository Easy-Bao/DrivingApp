import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_avatar_button.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_photo.dart';

class const TrackDriverPanel({
  super.key,
  required this.ride,
  required this.statusTitle,
  required this.statusSubtitle,
  required this.etaText,
  this.driverName,
  this.vehicleSummary,
  this.driverRating,
  required this.unreadChatMessagesCount,
  this.showContactActions = true,
  this.isCancellingTrip = false,
  this.hasArrived,
  this.isInTransit,
  required this.onChatDriverPressed,
  this.onCallDriverPressed,
  required this.onReportDriverPressed,
  this.onDriverProfilePressed,
  required this.onCancelTripPressed,
  this.onEmergencyStopPressed,
}) extends StatelessWidget {
  final RideSnapshot ride;
  final String statusTitle;
  final String statusSubtitle;
  final String etaText;
  final String? driverName;
  final String? vehicleSummary;
  final String? driverRating;
  final int unreadChatMessagesCount;
  final bool showContactActions;
  final bool isCancellingTrip;
  final bool? hasArrived;
  final bool? isInTransit;
  final VoidCallback onChatDriverPressed;

  final VoidCallback? onCallDriverPressed;
  final VoidCallback onReportDriverPressed;
  final VoidCallback? onDriverProfilePressed;
  final VoidCallback onCancelTripPressed;
  final VoidCallback? onEmergencyStopPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final hairline = colors.outlineVariant.withValues(alpha: 0.7);
    final name = driverName?.trim().isNotEmpty == true
        ? driverName!.trim()
        : ride.displayDriverName;
    final vehicle = vehicleSummary?.trim().isNotEmpty == true
        ? vehicleSummary!.trim()
        : ride.displayVehicleSummary;
    final rating = driverRating?.trim().isNotEmpty == true
        ? driverRating!.trim()
        : ride.displayDriverRating;
    final onTrip = isInTransit ?? ride.status == 'in_transit';
    final arrived = (hasArrived ?? ride.status == 'arrived') && !onTrip;
    final transitionDuration = AppMotion.resolveDuration(
      context,
      AppMotion.medium,
    );
    final milestone = onTrip
        ? _PassengerTripMilestone(
            key: const ValueKey('passenger-milestone-in-transit'),
            label: 'Trip in progress',
            backgroundColor: context.semanticColors.infoContainer,
            foregroundColor: context.semanticColors.onInfoContainer,
          )
        : arrived
        ? _PassengerTripMilestone(
            key: const ValueKey('passenger-milestone-arrived'),
            label: 'Driver arrived',
            backgroundColor: context.semanticColors.successContainer,
            foregroundColor: context.semanticColors.onSuccessContainer,
          )
        : null;

    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        boxShadow: AppShadow.sheet,
      ),
      child: Material(
        color: colors.surfaceContainerLowest,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppLayout.pagePadding,
            AppSpacing.xl,
            AppLayout.pagePadding,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedSize(
                duration: transitionDuration,
                curve: AppMotion.easeOut,
                alignment: Alignment.topLeft,
                child: AnimatedSwitcher(
                  duration: transitionDuration,
                  switchInCurve: AppMotion.easeOut,
                  switchOutCurve: AppMotion.easeOutReverse,
                  child: milestone == null
                      ? const SizedBox.shrink()
                      : Padding(
                          key: milestone.key,
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: milestone,
                          ),
                        ),
                ),
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.sm,
                children: [
                  Text(
                    statusTitle,
                    style: context.textStyles.titleLarge?.copyWith(
                      color: colors.onSurface,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (etaText.trim().isNotEmpty) _EtaBadge(etaText),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                statusSubtitle,
                style: context.textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (ride.farePesos case final fare?) ...[
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Agreed fare',
                        style: context.textStyles.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        formatPesoAmount(fare),
                        textAlign: TextAlign.end,
                        style: context.textStyles.titleMedium?.tabular.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Divider(height: 1, color: hairline),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  DriverAvatarButton(
                    driverName: name,
                    onPressed: onDriverProfilePressed,
                    child: DriverPhoto(
                      driverId: ride.driverId,
                      size: 48,
                      fallback: CircleAvatar(
                        radius: 24,
                        backgroundColor: colors.surfaceContainerHighest,
                        foregroundColor: colors.onSurface,
                        child: const AppIcon(AppIcons.account, size: 22),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.titleMedium?.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          vehicle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.bodySmall?.tabular.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        if (rating != null && rating.trim().isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Semantics(
                            label: '$rating out of 5 stars',
                            excludeSemantics: true,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppIcon(
                                  AppIcons.starFilled,
                                  size: 16,
                                  color: context.semanticColors.rating,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  rating,
                                  style: context.textStyles.labelSmall?.tabular
                                      .copyWith(color: colors.onSurface),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (showContactActions) ...[
                    if (onCallDriverPressed case final onCall?) ...[
                      const SizedBox(width: AppSpacing.sm),
                      IconButton.filledTonal(
                        tooltip: 'Call driver',
                        onPressed: onCall,
                        style:
                            IconButton.styleFrom(
                              minimumSize: const Size.square(
                                AppSize.minimumTouchTarget,
                              ),
                              enableFeedback: false,
                              splashFactory: NoSplash.splashFactory,
                            ).copyWith(
                              overlayColor: AppQuietInteraction.focusOverlay(
                                colors.primary,
                              ),
                            ),
                        icon: const AppIcon(AppIcons.phone, size: 19),
                      ),
                    ],
                    const SizedBox(width: AppSpacing.sm),
                    Badge(
                      isLabelVisible: unreadChatMessagesCount > 0,
                      label: Semantics(
                        label: '$unreadChatMessagesCount unread',
                        excludeSemantics: true,
                        child: Text(
                          '$unreadChatMessagesCount',
                          style: context.textStyles.labelSmall?.tabular
                              .copyWith(color: colors.onError),
                        ),
                      ),
                      child: IconButton.filledTonal(
                        tooltip: 'Message driver',
                        onPressed: onChatDriverPressed,
                        style:
                            IconButton.styleFrom(
                              minimumSize: const Size.square(
                                AppSize.minimumTouchTarget,
                              ),
                              enableFeedback: false,
                              splashFactory: NoSplash.splashFactory,
                            ).copyWith(
                              overlayColor: AppQuietInteraction.focusOverlay(
                                colors.primary,
                              ),
                            ),
                        icon: const AppIcon(AppIcons.messageCircle, size: 19),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Divider(height: 1, color: hairline),
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onReportDriverPressed,
                  style: AppQuietInteraction.textButtonStyle(
                    colors,
                    foregroundColor: colors.onSurfaceVariant,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                  ),
                  icon: const AppIcon(AppIcons.flag, size: 16),
                  label: const Text('Report issue'),
                ),
              ),
              if (!onTrip) ...[
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  style: AppQuietInteraction.outlinedButtonStyle(
                    context,
                    foregroundColor: colors.error,
                  ),
                  onPressed: isCancellingTrip ? null : onCancelTripPressed,
                  child: Text(isCancellingTrip ? 'Cancelling…' : 'Cancel ride'),
                ),
              ],
              if (onTrip && onEmergencyStopPressed != null) ...[
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  key: const ValueKey('passenger-emergency-stop'),
                  style: AppQuietInteraction.outlinedButtonStyle(
                    context,
                    foregroundColor: colors.error,
                  ),
                  onPressed: onEmergencyStopPressed,
                  child: const Text('End trip for safety'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class const _EtaBadge(this.label) extends StatelessWidget {
  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colorScheme.primary,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Text(
          label,
          key: const ValueKey('live-trip-eta'),
          style: context.textStyles.titleLarge?.tabular.copyWith(
            color: context.colorScheme.onPrimary,
          ),
        ),
      ),
    );
  }
}

class const _PassengerTripMilestone({
  super.key,
  required this.label,
  required this.backgroundColor,
  required this.foregroundColor,
}) extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + 1,
        ),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          label,
          style: context.textStyles.labelMedium?.copyWith(
            color: foregroundColor,
          ),
        ),
      ),
    );
  }
}
