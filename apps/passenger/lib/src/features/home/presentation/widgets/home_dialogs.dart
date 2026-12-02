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
    title: 'Active Ride in Progress',
    content:
        'You already have an active trip with $driverName. Please complete or cancel your ongoing ride before booking another.',
    primaryLabel: 'Resume Trip',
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
    title = 'Driver Accepted Your Trip';
    content = 'Your driver has already accepted your ride. Please resume or complete your ongoing trip before booking another.';
    primaryLabel = 'Resume Trip';
    final matchedRideId = switch (bookingState) {
      BookingDriverMatched(:final rideId) => rideId,
      BookingRideRecovered(:final rideId) => rideId,
      _ => null,
    };
    primaryAction = () => onResumeMatchedRide(matchedRideId);
  } else if (isRecoveryFailure) {
    title = 'Booking Request in Progress';
    content = 'We are still confirming your active ride request. Retry checking its status before booking another.';
    primaryLabel = 'Retry';
    primaryAction = onRetryRecovery;
  } else if (isRecovering) {
    title = 'Booking Request in Progress';
    content = 'We are checking your current ride request. Please wait a moment before booking another.';
    primaryLabel = activeSearch != null ? 'View Request' : null;
    primaryAction = activeSearch == null
        ? null
        : () => onOpenActiveSearch(activeSearch);
  } else if (bookingState is BookingFindingNearbyDrivers) {
    final destinationName =
        activeSearch?.trip.destination.name.trim() ??
        bookingState.trip.destination.name.trim();
    title = 'Driver Search in Progress';
    content = destinationName.isNotEmpty
        ? 'You are already looking for a driver to $destinationName. View or cancel it before starting another booking.'
        : 'You are already looking for a driver. View or cancel your current search before starting another booking.';
    primaryLabel = activeSearch != null ? 'View Search' : null;
    primaryAction = activeSearch == null
        ? null
        : () => onOpenActiveSearch(activeSearch);
  } else {
    final destinationName = activeSearch?.trip.destination.name.trim() ?? '';
    title = 'Booking Request in Progress';
    content = destinationName.isNotEmpty
        ? 'You already have a ride request to $destinationName waiting for a driver. View or cancel it before booking another.'
        : 'You already have a ride request waiting for a driver. Please wait for a response or cancel it before booking another.';
    primaryLabel = activeSearch != null ? 'View Request' : null;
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
    showDragHandle: false,
    backgroundColor: Colors.transparent,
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
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: sheetContext.textStyles.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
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
              overlayColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.focused)
                    ? colors.error.withValues(alpha: 0.12)
                    : Colors.transparent,
              ),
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
                        child: Icon(
                          LucideIcons.trash_2,
                          color: colors.error,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Remove shortcut',
                          style: sheetContext.textStyles.bodyLarge?.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w600,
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
