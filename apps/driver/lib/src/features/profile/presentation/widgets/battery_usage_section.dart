import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/telemetry/battery_optimization.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

/// Shown only while battery optimization can delay location updates and
/// ride requests. It checks again whenever the app returns to the
/// foreground, so it disappears once the driver changes the setting.
class BatteryUsageSection extends StatefulWidget {
  const BatteryUsageSection({
    super.key,
    this.isOptimizationEnabled = BatteryOptimization.isOptimizationEnabled,
    this.openSettings = BatteryOptimization.openSettings,
  });

  final Future<bool> Function() isOptimizationEnabled;
  final Future<bool> Function() openSettings;

  @override
  State<BatteryUsageSection> createState() => _BatteryUsageSectionState();
}

class _BatteryUsageSectionState extends State<BatteryUsageSection>
    with WidgetsBindingObserver {
  bool _restricted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_check());
  }

  Future<void> _check() async {
    final restricted = await widget.isOptimizationEnabled();
    if (!mounted || restricted == _restricted) return;
    setState(() => _restricted = restricted);
  }

  @override
  Widget build(BuildContext context) {
    if (!_restricted) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: AppSettingsSection(
        label: 'Device',
        children: [
          AppSettingsNavigationTile(
            icon: LucideIcons.battery_warning,
            title: 'Battery use',
            subtitle: 'Battery saver may delay ride requests',
            onTap: () => unawaited(widget.openSettings()),
          ),
        ],
      ),
    );
  }
}
