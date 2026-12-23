import 'package:design_system/design_system.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_status_sheet.dart';
import 'package:passenger/src/features/booking/presentation/widgets/no_driver_picture.dart';

class const FindingDriverNoDriverPanel({
  super.key,
  required this.fare,
  required this.destination,
  this.pickupAddress,
  this.requestExpired = false,
  required this.onRetryPressed,
  required this.onCancelPressed,
  this.isCanceling = false,
}) extends StatelessWidget {
  final double fare;
  final Place destination;
  final String? pickupAddress;
  final bool requestExpired;
  final VoidCallback onRetryPressed;
  final VoidCallback onCancelPressed;
  final bool isCanceling;

  @override
  Widget build(BuildContext context) {
    return FindingDriverStatusSheet(
      picture: requestExpired
          ? const NoDriverPicture()
          : const AppIllustrationPicture(
              AppIllustration.driverNotFound,
              height: 80,
            ),
      title: requestExpired ? 'No driver accepted' : 'No drivers nearby',
      message: requestExpired
          ? 'Search again or choose another driver.'
          : 'Try again in a moment.',
      destination: destination.name,
      pickupAddress: pickupAddress,
      fare: fare,
      primaryAction: onRetryPressed,
      primaryActionLabel: 'Search again',
      onCancelPressed: onCancelPressed,
      isCanceling: isCanceling,
    );
  }
}
