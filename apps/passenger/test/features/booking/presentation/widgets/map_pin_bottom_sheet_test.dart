import 'package:design_system/design_system.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/map_pin_bottom_sheet.dart';

void main() {
  Future<({List<String> taps})> pumpSheet(
    WidgetTester tester, {
    bool isGeocoding = false,
    bool isLocatingCurrent = false,
  }) async {
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: MapPinBottomSheet(
              locationLabel: 'Pickup',
              confirmationLabel: 'Confirm pickup',
              address: 'Rizal Avenue corner Magsaysay Street',
              subAddress: 'Pagadian City',
              isGeocoding: isGeocoding,
              isLocatingCurrent: isLocatingCurrent,
              onUseCurrentLocation: () => taps.add('locate'),
              onConfirm: () => taps.add('confirm'),
            ),
          ),
        ),
      ),
    );
    return (taps: taps);
  }

  testWidgets('confirms the resolved spot and recentres on request', (
    tester,
  ) async {
    final result = await pumpSheet(tester);

    expect(find.text('Pickup'), findsOneWidget);
    expect(find.text('Rizal Avenue corner Magsaysay Street'), findsOneWidget);
    expect(find.text('Pagadian City'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('map-pin-locate')));
    await tester.tap(find.text('Confirm pickup'));
    expect(result.taps, ['locate', 'confirm']);
  });

  testWidgets('blocks confirmation while the address is resolving', (
    tester,
  ) async {
    final result = await pumpSheet(tester, isGeocoding: true);

    await tester.tap(find.text('Confirm pickup'));
    expect(result.taps, isEmpty);
  });

  testWidgets('shows progress and ignores taps while locating', (tester) async {
    final result = await pumpSheet(tester, isLocatingCurrent: true);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('map-pin-locate')));
    expect(result.taps, isEmpty);
  });

  testWidgets('exposes locate semantic tap only when not locating', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    final idle = await pumpSheet(tester);
    tester.semantics.tap(find.semantics.byLabel('Use my current location'));
    await tester.pump();
    expect(idle.taps, ['locate']);

    final locating = await pumpSheet(tester, isLocatingCurrent: true);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Use my current location'))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isFalse,
    );
    expect(locating.taps, isEmpty);

    semantics.dispose();
  });
}
