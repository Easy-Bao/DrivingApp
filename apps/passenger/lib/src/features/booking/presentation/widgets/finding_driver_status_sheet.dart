import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_sheet.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_trip_card.dart';

class const FindingDriverStatusSheet({
  super.key,
  required this.illustration,
  required this.title,
  required this.message,
  required this.destination,
  this.pickupAddress,
  required this.fare,
  required this.onCancelPressed,
  required this.primaryAction,
  required this.primaryActionLabel,
  this.isCanceling = false,
}) extends StatelessWidget {
  final AppIllustration illustration;
  final String title;
  final String message;
  final String destination;
  final String? pickupAddress;
  final double fare;
  final VoidCallback onCancelPressed;
  final VoidCallback primaryAction;
  final String primaryActionLabel;
  final bool isCanceling;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final pickup = pickupAddress?.trim() ?? '';
    return FindingDriverSheet(
      key: const ValueKey('finding-driver-status-sheet'),
      maxHeightFactor: 0.85,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppLayout.pagePadding,
          AppSpacing.xl,
          AppLayout.pagePadding,
          AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FindingDriverSheetHeader(
              title: Text(title),
              subtitle: message,
              trailing: AppIllustrationPicture(illustration, height: 76),
            ),
            const SizedBox(height: AppSpacing.lg),
            FindingDriverTripCard(
              key: const ValueKey('finding-driver-trip-context'),
              pickup: pickup.isEmpty ? 'Current location' : pickup,
              destination: destination,
              fare: fare,
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: isCanceling ? null : primaryAction,
              style: AppQuietInteraction.filledButtonStyle(context),
              child: Text(primaryActionLabel),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: isCanceling ? null : onCancelPressed,
              style: AppQuietInteraction.actionTextButtonStyle(
                context,
                foregroundColor: colors.error,
              ),
              child: isCanceling
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.error,
                        semanticsLabel: 'Canceling search',
                      ),
                    )
                  : const Text('Cancel search'),
            ),
          ],
        ),
      ),
    );
  }
}
