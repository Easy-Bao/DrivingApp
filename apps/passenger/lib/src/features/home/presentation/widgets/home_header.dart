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
    final textStyles = context.textStyles;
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
                    Text(
                      'RideCo',
                      style: textStyles.titleMedium?.copyWith(
                        color: colors.onSurface,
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
                    const SizedBox(height: AppSpacing.lg),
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
