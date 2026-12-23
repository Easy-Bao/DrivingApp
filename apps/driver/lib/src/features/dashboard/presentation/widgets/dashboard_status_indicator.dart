import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class DashboardAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DashboardAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: context.canvasColor,
      titleSpacing: AppLayout.pagePadding,
      toolbarHeight: 72,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              'RideCo',
              style: context.textStyles.displaySmall?.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          DecoratedBox(
            decoration: BoxDecoration(
              color: context.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Text(
                'Driver',
                style: context.textStyles.labelMedium?.copyWith(
                  color: context.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const DashboardStatusIndicator({
  super.key,
  required this.isOnline,
  required this.statusPulse,
  this.vehicleType,
}) extends StatelessWidget {
  final bool isOnline;
  final Animation<double> statusPulse;
  final String? vehicleType;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final onlineColor = context.semanticColors.online;
    final motion = AppMotion.resolveDuration(context, AppMotion.fast);
    final animatePulse = isOnline && !AppMotion.reduceMotion(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: SizedBox.square(
            dimension: 72,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedContainer(
                  duration: motion,
                  curve: AppMotion.easeOut,
                  decoration: BoxDecoration(
                    color: isOnline
                        ? onlineColor.withValues(alpha: 0.08)
                        : colorScheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                ),
                if (isOnline)
                  RepaintBoundary(
                    child: FadeTransition(
                      opacity: animatePulse
                          ? statusPulse.drive(
                              Tween<double>(begin: 0.25, end: 0.5),
                            )
                          : const AlwaysStoppedAnimation<double>(0.4),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: onlineColor),
                        ),
                      ),
                    ),
                  ),
                Center(
                  child: AnimatedSwitcher(
                    duration: motion,
                    switchInCurve: AppMotion.easeOut,
                    switchOutCurve: AppMotion.easeOutReverse,
                    child: KeyedSubtree(
                      key: ValueKey<bool>(isOnline),
                      child: isOnline
                          ? AppIcon(
                              AppIcons.radio,
                              size: 32,
                              color: onlineColor,
                            )
                          : AppVehiclePicture.of(vehicleType, width: 44) ??
                                AppIcon(
                                  AppIcons.tuktuk,
                                  size: 32,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          isOnline ? 'Ready for your next ride' : 'No ride requests yet',
          textAlign: TextAlign.center,
          style: context.textStyles.titleMedium?.copyWith(
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Text(
            isOnline
                ? 'New ride requests will appear here.'
                : 'They appear here once you are online.',
            textAlign: TextAlign.center,
            style: context.textStyles.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
