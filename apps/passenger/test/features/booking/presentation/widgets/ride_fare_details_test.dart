import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/booking.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_fare_details.dart';

void main() {
  Widget buildSubject({required FareEstimate fareResult}) {
    return MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(
        body: RideFareDetails(
          passengerName: 'Avery Cruz',
          fareResult: fareResult,
          offeredFare: fareResult.totalFare,
          tipAmount: 0,
          totalFare: fareResult.totalFare,
          onBackPressed: () {},
        ),
      ),
    );
  }

  testWidgets('itemizes dynamic surge multiplier when surge charge exists', (
    tester,
  ) async {
    const fareWithSurge = FareEstimate(
      baseFare: 20,
      distanceCharge: 10,
      timeCharge: 10,
      surgeCharge: 12,
      totalFare: 52,
    );

    await tester.pumpWidget(buildSubject(fareResult: fareWithSurge));

    expect(find.text('Dynamic surge (1.3x)'), findsOneWidget);
    expect(find.text('₱12.00'), findsOneWidget);
  });

  testWidgets('hides surge line when surge charge is zero', (tester) async {
    const fareWithoutSurge = FareEstimate(
      baseFare: 20,
      distanceCharge: 10,
      timeCharge: 10,
      surgeCharge: 0,
      totalFare: 40,
    );

    await tester.pumpWidget(buildSubject(fareResult: fareWithoutSurge));

    expect(find.textContaining('Dynamic surge'), findsNothing);
  });

  testWidgets('shows which charges are paid for each person', (tester) async {
    const groupFare = FareEstimate(
      baseFare: 60,
      distanceCharge: 30,
      timeCharge: 15,
      surgeCharge: 0,
      totalFare: 109,
      airportSurcharge: 4,
      passengerCount: 3,
    );

    await tester.pumpWidget(buildSubject(fareResult: groupFare));

    expect(find.text('Base fare × 3'), findsOneWidget);
    expect(find.text('Distance × 3'), findsOneWidget);
    expect(find.text('Time × 3'), findsOneWidget);
    expect(find.text('Airport pickup'), findsOneWidget);
  });
}
