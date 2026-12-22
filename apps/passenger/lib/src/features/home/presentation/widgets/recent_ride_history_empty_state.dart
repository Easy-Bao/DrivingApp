import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const RecentRideHistoryEmptyState({required this.isGuest, super.key})
    extends StatelessWidget {
  final bool isGuest;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(
        bottom: AppFloatingTabBar.height + AppSpacing.xxxl,
      ),
      child: AppEmptyView(
        icon: isGuest ? AppIcons.tuktuk : AppIcons.route,
        title: isGuest ? 'Your trips, in one place' : 'No recent trips yet',
        message: isGuest
            ? 'Sign in or create an account to book rides and keep your trip history here.'
            : 'Your recent ride history will appear here.',
      ),
    );
  }
}
