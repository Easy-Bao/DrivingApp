import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/home/presentation/widgets/home_sections.dart';

class const HomeHeader({
  super.key,
  required this.horizontalPadding,
  required this.onSearchTap,
  required this.onRetryLocation,
}) extends StatelessWidget {
  final double horizontalPadding;
  final VoidCallback onSearchTap;
  final VoidCallback onRetryLocation;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(AppRadius.sheet),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.pageMaxWidth,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  AppSpacing.lg,
                  horizontalPadding,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _HeaderGreeting(),
                    HomeSearchBar(onTap: onSearchTap),
                    const SizedBox(height: AppSpacing.md),
                    HomePickupStatus(onRetry: onRetryLocation),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _HeaderGreeting() extends StatelessWidget {
  static const _vehicleWidth = 124.0;
  static const _largestTextScaleWithVehicle = 1.4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;
    final showsVehicle =
        MediaQuery.textScalerOf(context).scale(1) <=
        _largestTextScaleWithVehicle;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RideCo',
                  style: textStyles.titleMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Semantics(
                  header: true,
                  child: Text(
                    'Where to today?',
                    style: textStyles.displaySmall?.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showsVehicle)
          AppDriveIn(
            child: AppVehiclePicture.of('baobao', width: _vehicleWidth)!,
          ),
      ],
    );
  }
}
