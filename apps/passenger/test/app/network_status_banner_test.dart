import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('explains trouble without technical words', (tester) async {
    final coordinator = NetworkAvailabilityCoordinator();
    addTearDown(coordinator.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AppNetworkStatusHost(
          coordinator: coordinator,
          child: const SizedBox.expand(),
        ),
      ),
    );

    coordinator.recordResponse(
      Response<Object?>(
        requestOptions: RequestOptions(path: '/sign-in'),
        statusCode: 503,
      ),
    );
    await tester.pump();

    expect(find.text('We are having trouble. Try again soon.'), findsOneWidget);
    expect(find.textContaining('unavailable'), findsNothing);
  });
}
