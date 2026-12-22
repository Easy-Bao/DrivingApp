import 'dart:math' as math;

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/dashboard/presentation/widgets/availability_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('online status stands out on a dark card with readable text', (
    tester,
  ) async {
    final semanticsHandle = tester.ensureSemantics();
    bool? requestedAvailability;

    await tester.pumpWidget(
      _buildCard(
        isOnline: true,
        onChanged: (value) => requestedAvailability = value,
      ),
    );

    final card = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    final decoration = card.decoration! as BoxDecoration;
    final colors = AppTheme.main.colorScheme;

    expect(decoration.color, colors.primary);
    expect(decoration.border, isNull);
    for (final label in ['Online', 'Available for ride requests nearby']) {
      final color = tester.widget<Text>(find.text(label)).style!.color!;
      expect(
        _contrastRatio(Color.alphaBlend(color, colors.primary), colors.primary),
        greaterThanOrEqualTo(4.5),
      );
    }
    expect(find.text('Available for ride requests nearby'), findsOneWidget);

    final switchFinder = find.byType(Switch);
    expect(tester.getSize(switchFinder).height, greaterThanOrEqualTo(48));
    expect(find.bySemanticsLabel('Driver availability'), findsOneWidget);

    await tester.tap(switchFinder);
    expect(requestedAvailability, isFalse);
    semanticsHandle.dispose();
  });

  testWidgets('active ride blocks going offline and explains why', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildCard(
        isOnline: true,
        hasActiveRide: true,
        onChanged: (_) => fail('Active trips must block the offline switch.'),
      ),
    );

    expect(find.text('Online'), findsOneWidget);
    expect(
      find.text('Finish your active trip before going offline'),
      findsOneWidget,
    );
    expect(find.text('Available for ride requests nearby'), findsNothing);
    final lockedSwitch = tester.widget<Switch>(find.byType(Switch));
    expect(lockedSwitch.onChanged, isNull);
    final semantics = AppTheme.main.extension<AppSemanticColors>()!;
    const lockedOn = {WidgetState.selected, WidgetState.disabled};
    expect(lockedSwitch.thumbColor!.resolve(lockedOn), semantics.onSuccess);
    expect(lockedSwitch.trackColor!.resolve(lockedOn), semantics.online);
  });

  testWidgets('offline status retains clear copy and a neutral label', (
    tester,
  ) async {
    await tester.pumpWidget(_buildCard(isOnline: false));

    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Switch online to start receiving rides'), findsOneWidget);

    final card = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    expect(
      (card.decoration! as BoxDecoration).color,
      AppTheme.main.colorScheme.surfaceContainerHighest,
    );
  });
}

Widget _buildCard({
  required bool isOnline,
  bool isToggling = false,
  bool hasActiveRide = false,
  ValueChanged<bool>? onChanged,
}) {
  return MaterialApp(
    theme: AppTheme.main,
    home: Scaffold(
      body: AvailabilityCard(
        isOnline: isOnline,
        isToggling: isToggling,
        hasActiveRide: hasActiveRide,
        statusPulse: const AlwaysStoppedAnimation<double>(1),
        onChanged: onChanged,
      ),
    ),
  );
}

double _contrastRatio(Color foreground, Color background) {
  final foregroundLuminance = foreground.computeLuminance();
  final backgroundLuminance = background.computeLuminance();
  final lighter = math.max(foregroundLuminance, backgroundLuminance);
  final darker = math.min(foregroundLuminance, backgroundLuminance);
  return (lighter + 0.05) / (darker + 0.05);
}
