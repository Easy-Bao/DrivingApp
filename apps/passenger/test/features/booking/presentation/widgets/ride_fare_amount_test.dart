import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_fare_amount.dart';

void main() {
  Widget fare(double amount, {bool reduceMotion = false}) => MaterialApp(
    theme: AppTheme.main,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: child!,
    ),
    home: Scaffold(
      body: Center(child: RideFareAmount(amount: amount)),
    ),
  );

  final characters = find.descendant(
    of: find.byType(RideFareAmount),
    matching: find.byType(Text),
  );
  final rolling = find.descendant(
    of: find.byType(RideFareAmount),
    matching: find.byType(ShaderMask),
  );

  String shown(WidgetTester tester) =>
      tester.widgetList<Text>(characters).map((text) => text.data).join();

  testWidgets('rolls only the digits that change', (tester) async {
    await tester.pumpWidget(fare(28));
    expect(shown(tester), '₱28.00');
    expect(rolling, findsNothing);

    await tester.pumpWidget(fare(84));
    await tester.pump(const Duration(milliseconds: 100));
    expect(rolling, findsOneWidget);
    expect(characters, findsNWidgets('₱28.00'.length + 2));
    expect(find.bySemanticsLabel('₱84.00'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(shown(tester), '₱84.00');
    expect(rolling, findsNothing);
  });

  testWidgets('makes room for a longer fare and gives it back', (tester) async {
    await tester.pumpWidget(fare(84));
    final narrow = tester.getSize(find.byType(RideFareAmount)).width;

    await tester.pumpWidget(fare(1112.5));
    await tester.pumpAndSettle();
    expect(shown(tester), '₱1,112.50');
    expect(
      tester.getSize(find.byType(RideFareAmount)).width,
      greaterThan(narrow),
    );

    await tester.pumpWidget(fare(56));
    await tester.pumpAndSettle();
    expect(shown(tester), '₱56.00');
    expect(tester.getSize(find.byType(RideFareAmount)).width, narrow);

    await tester.pumpWidget(fare(112));
    await tester.pumpAndSettle();
    expect(shown(tester), '₱112.00');
  });

  testWidgets('lands on the last fare when it changes while rolling', (
    tester,
  ) async {
    await tester.pumpWidget(fare(28));
    for (final amount in [56.0, 84.0, 112.0, 140.0, 112.0, 84.0]) {
      await tester.pumpWidget(fare(amount));
      await tester.pump(const Duration(milliseconds: 90));
    }
    await tester.pumpAndSettle();
    expect(shown(tester), '₱84.00');
    expect(tester.takeException(), isNull);
  });

  testWidgets('changes at once when motion is reduced', (tester) async {
    await tester.pumpWidget(fare(28, reduceMotion: true));
    await tester.pumpWidget(fare(84, reduceMotion: true));
    await tester.pump();
    expect(shown(tester), '₱84.00');
    expect(rolling, findsNothing);
  });
}
