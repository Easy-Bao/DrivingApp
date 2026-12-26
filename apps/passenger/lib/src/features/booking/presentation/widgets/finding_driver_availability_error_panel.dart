import 'package:design_system/design_system.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_status_sheet.dart';

class const FindingDriverAvailabilityErrorPanel({
  super.key,
  required this.message,
  required this.fare,
  required this.destination,
  required this.onRetryPressed,
  required this.onCancelPressed,
  this.isCanceling = false,
}) extends StatelessWidget {
  final String message;
  final double fare;
  final Place destination;
  final VoidCallback onRetryPressed;
  final VoidCallback onCancelPressed;
  final bool isCanceling;

  @override
  Widget build(BuildContext context) {
    return FindingDriverStatusSheet(
      picture: const AppIllustrationPicture(
        AppIllustration.offline,
        maxSize: AppSize.illustrationCompactSize,
      ),
      title: 'Unable to find drivers',
      message: message,
      destination: destination.name,
      fare: fare,
      primaryAction: onRetryPressed,
      primaryActionLabel: 'Try again',
      onCancelPressed: onCancelPressed,
      isCanceling: isCanceling,
    );
  }
}
