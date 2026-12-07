import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const ChatHeader({
  super.key,
  required this.name,
  this.vehicle = '',
  this.isPeerTyping = false,
  this.isReconnecting = false,
}) extends StatelessWidget {
  final String name;
  final String vehicle;
  final bool isPeerTyping;
  final bool isReconnecting;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed.characters.first;
    final (subtitle, subtitleColor) = isPeerTyping
        ? ('typing…', colors.primary)
        : isReconnecting
        ? ('Reconnecting…', colors.onSurfaceVariant)
        : (vehicle, colors.onSurfaceVariant);
    final motion = AppMotion.resolveDuration(context, AppMotion.fast);

    return Row(
      children: [
        ExcludeSemantics(
          child: CircleAvatar(
            radius: 19,
            backgroundColor: colors.primaryContainer,
            foregroundColor: colors.onPrimaryContainer,
            child: Text(
              initial.toUpperCase(),
              style: context.textStyles.titleMedium?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
              AnimatedSize(
                duration: motion,
                curve: AppMotion.easeOut,
                alignment: Alignment.topLeft,
                child: ClipRect(
                  child: AnimatedSwitcher(
                    duration: motion,
                    switchInCurve: AppMotion.easeOut,
                    switchOutCurve: AppMotion.easeOutReverse,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previous, ?current],
                    ),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.2),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: subtitle.isEmpty
                        ? const SizedBox(key: ValueKey<String>(''))
                        : Semantics(
                            key: ValueKey<String>(subtitle),
                            liveRegion: isPeerTyping,
                            child: Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textStyles.bodySmall?.copyWith(
                                color: subtitleColor,
                                fontWeight: isPeerTyping
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
