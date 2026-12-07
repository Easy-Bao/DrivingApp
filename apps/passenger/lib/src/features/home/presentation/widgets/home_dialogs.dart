import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';

Future<void> showHomeActiveRideBlockedDialog(
  BuildContext context, {
  required String driverName,
  required VoidCallback onResumeTrip,
}) {
  return _showHomeNoticeDialog(
    context,
    title: 'Ride in progress',
    content: 'Finish or cancel your ride with $driverName first.',
    primaryLabel: 'Resume trip',
    onPrimaryAction: onResumeTrip,
  );
}

Future<void> showHomeActiveBookingBlockedDialog(
  BuildContext context, {
  required BookingState bookingState,
  required ActiveDriverSearch? activeSearch,
  required VoidCallback onRetryRecovery,
  required ValueChanged<String?> onResumeMatchedRide,
  required ValueChanged<ActiveDriverSearch> onOpenActiveSearch,
}) {
  final isMatchedOrRecovered =
      bookingState is BookingDriverMatched ||
      bookingState is BookingRideRecovered;
  final isRecoveryFailure = bookingState is BookingSessionRecoveryFailure;
  final isRecovering = bookingState is BookingSessionRecoveryInProgress;

  final String title;
  final String content;
  final String? primaryLabel;
  VoidCallback? primaryAction;

  if (isMatchedOrRecovered) {
    title = 'Driver on the way';
    content = 'Your driver accepted. Finish this trip first.';
    primaryLabel = 'Resume trip';
    final matchedRideId = switch (bookingState) {
      BookingDriverMatched(:final rideId) => rideId,
      BookingRideRecovered(:final rideId) => rideId,
      _ => null,
    };
    primaryAction = () => onResumeMatchedRide(matchedRideId);
  } else if (isRecoveryFailure) {
    title = 'Request in progress';
    content = 'Unable to check your request. Try again.';
    primaryLabel = 'Retry';
    primaryAction = onRetryRecovery;
  } else if (isRecovering) {
    title = 'Request in progress';
    content = 'Checking your request. Try again in a moment.';
    primaryLabel = activeSearch != null ? 'View request' : null;
    primaryAction = activeSearch == null
        ? null
        : () => onOpenActiveSearch(activeSearch);
  } else if (bookingState is BookingFindingNearbyDrivers) {
    final destinationName =
        activeSearch?.trip.destination.name.trim() ??
        bookingState.trip.destination.name.trim();
    title = 'Search in progress';
    content = destinationName.isNotEmpty
        ? 'You are already looking for a driver to $destinationName.'
        : 'You are already looking for a driver.';
    primaryLabel = activeSearch != null ? 'View search' : null;
    primaryAction = activeSearch == null
        ? null
        : () => onOpenActiveSearch(activeSearch);
  } else {
    final destinationName = activeSearch?.trip.destination.name.trim() ?? '';
    title = 'Request in progress';
    content = destinationName.isNotEmpty
        ? 'Your request to $destinationName is waiting for a driver.'
        : 'Your request is waiting for a driver.';
    primaryLabel = activeSearch != null ? 'View request' : null;
    primaryAction = activeSearch == null
        ? null
        : () => onOpenActiveSearch(activeSearch);
  }

  return _showHomeNoticeDialog(
    context,
    title: title,
    content: content,
    primaryLabel: primaryLabel,
    onPrimaryAction: primaryAction,
  );
}

Future<void> _showHomeNoticeDialog(
  BuildContext context, {
  required String title,
  required String content,
  String? primaryLabel,
  VoidCallback? onPrimaryAction,
}) {
  final hasPrimaryAction = primaryLabel != null && onPrimaryAction != null;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AppConfirmDialog(
      title: title,
      message: content,
      confirmLabel: hasPrimaryAction ? primaryLabel : 'Dismiss',
      cancelLabel: hasPrimaryAction ? 'Dismiss' : null,
      onConfirm: () {
        Navigator.pop(dialogContext);
        if (hasPrimaryAction) onPrimaryAction();
      },
      onCancel: hasPrimaryAction ? () => Navigator.pop(dialogContext) : null,
    ),
  );
}

Future<void> showSavedPlaceChipOptionsSheet(
  BuildContext context, {
  required String label,
  required Future<void> Function() onRemove,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: AnimationStyle(
      duration: AppMotion.resolveDuration(context, AppMotion.sheet),
      reverseDuration: AppMotion.resolveDuration(
        context,
        AppMotion.routeReverse,
      ),
      curve: AppMotion.drawer,
      reverseCurve: AppMotion.drawerReverse,
    ),
    builder: (sheetContext) {
      final colors = sheetContext.colorScheme;
      return AppBottomSheetContainer(
        padding: const EdgeInsets.fromLTRB(
          AppLayout.pagePadding,
          AppSpacing.md,
          AppLayout.pagePadding,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.xs),
            Semantics(
              header: true,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: sheetContext.textStyles.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Divider(
              height: 1,
              color: colors.outlineVariant.withValues(alpha: 0.7),
            ),
            InkWell(
              enableFeedback: false,
              splashFactory: NoSplash.splashFactory,
              overlayColor: AppQuietInteraction.focusOverlay(colors.error),
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await onRemove();
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSize.minimumTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: colors.errorContainer.withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            LucideIcons.trash_2,
                            color: colors.error,
                            size: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Remove shortcut',
                          style: sheetContext.textStyles.bodyLarge?.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
