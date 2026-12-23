import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/safe_navigation.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/ride_history/ride_history_routes.dart';

class const TripUnavailablePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AppSecondaryPage(
      title: 'Trip',
      onBack: () => context.popOrGoRoute(const HomeRoute()),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppLayout.pagePaddingWide),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIllustrationPicture(AppIllustration.mapRoute),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Trip details are unavailable.',
                textAlign: TextAlign.center,
                style: context.textStyles.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const ValueKey<String>('trip-unavailable-activity'),
                onPressed: () => const RideHistoryRoute().go(context),
                child: const Text('Go to Activity'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
