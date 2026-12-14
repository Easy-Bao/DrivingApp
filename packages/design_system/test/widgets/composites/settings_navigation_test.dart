import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('settings destinations keep a full touch target', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Scaffold(
          body: AppSettingsSection(
            label: 'Driver details',
            children: [
              AppSettingsNavigationTile(
                icon: AppIcons.carFront,
                title: 'Vehicle information',
                subtitle: 'Motorcycle · Plate XYZ-123',
                onTap: () => tapped = true,
              ),
            ],
          ),
        ),
      ),
    );

    final destination = find.byKey(
      const ValueKey<String>('settings-destination-Vehicle information'),
    );
    expect(tester.getSize(destination).height, greaterThanOrEqualTo(48));

    await tester.tap(destination);
    expect(tapped, isTrue);
  });

  testWidgets('a destination without a subtitle reads only its title', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Scaffold(
          body: AppSettingsNavigationTile(
            icon: AppIcons.lock,
            title: 'Change password',
            onTap: () {},
          ),
        ),
      ),
    );

    final destination = find.byKey(
      const ValueKey<String>('settings-destination-Change password'),
    );
    expect(tester.getSize(destination).height, greaterThanOrEqualTo(48));
    expect(find.bySemanticsLabel('Change password'), findsOneWidget);
    semantics.dispose();
  });
}
