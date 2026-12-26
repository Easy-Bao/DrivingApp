import 'package:design_system/design_system.dart';
import 'package:driver/src/features/dashboard/presentation/widgets/dashboard_status_indicator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    required bool isOnline,
    String? vehicleType,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(
        body: DashboardStatusIndicator(
          isOnline: isOnline,
          vehicleType: vehicleType,
          statusPulse: kAlwaysDismissedAnimation,
        ),
      ),
    ),
  );

  testWidgets('shows the vehicle of the driver while offline', (tester) async {
    await show(tester, isOnline: false, vehicleType: 'Tricycle');

    expect(find.byType(AppVehiclePicture), findsOneWidget);
    expect(find.byType(AppIcon), findsNothing);
  });

  testWidgets('shows a Bao Bao until the vehicle is known', (tester) async {
    await show(tester, isOnline: false);

    expect(find.byType(AppVehiclePicture), findsOneWidget);
    expect(find.byType(AppIcon), findsNothing);
    expect(
      tester.widget<AppSvg>(find.byType(AppSvg)).asset,
      'vehicles/bao_bao',
    );
  });

  testWidgets('shows the request signal while online', (tester) async {
    await show(tester, isOnline: true, vehicleType: 'Tricycle');

    expect(find.byType(AppVehiclePicture), findsNothing);
    expect(tester.widget<AppIcon>(find.byType(AppIcon)).icon, AppIcons.radio);
  });
}
