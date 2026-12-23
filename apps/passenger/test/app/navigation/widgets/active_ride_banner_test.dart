import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/widgets/active_ride_banner.dart';

void main() {
  testWidgets('shows active ride details and resumes tracking', (tester) async {
    var resumeCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: ActiveRideBanner(
            statusText: 'Driver arrived',
            driverName: 'Alex',
            vehicleType: 'Tricycle',
            vehicleInfo: 'Tricycle • ABC 123',
            onResume: () => resumeCount++,
          ),
        ),
      ),
    );

    expect(find.text('Driver arrived'), findsOneWidget);
    expect(find.text('Alex • Tricycle • ABC 123'), findsOneWidget);
    expect(find.byType(AppVehiclePicture), findsOneWidget);
    expect(find.text('Resume trip'), findsOneWidget);

    await tester.tap(find.text('Resume trip'));
    expect(resumeCount, 1);

    final bannerInk = tester.widget<InkWell>(
      find.byKey(const Key('active-ride-banner')),
    );
    expect(bannerInk.enableFeedback, isFalse);
    expect(bannerInk.splashFactory, NoSplash.splashFactory);
    expect(
      bannerInk.overlayColor?.resolve({WidgetState.pressed}),
      Colors.transparent,
    );
    expect(
      bannerInk.overlayColor?.resolve({WidgetState.focused}),
      isNot(Colors.transparent),
    );
  });
}
