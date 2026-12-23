import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const RecentRideHistoryEmptyState({required this.isGuest, super.key})
    extends StatelessWidget {
  final bool isGuest;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(
        bottom: AppFloatingTabBar.height + AppSpacing.lg,
      ),
      child: AppEmptyView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        illustration: AppIllustration.mapRoute,
        title: isGuest ? 'Your trips, in one place' : 'No recent trips yet',
        message: isGuest
            ? 'Sign in or create an account to book rides and keep your trip history here.'
            : 'Your recent ride history will appear here.',
      ),
    );
  }
}
