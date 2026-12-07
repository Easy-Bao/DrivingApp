import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const ChatTypingRow({
  super.key,
  required this.isVisible,
  required this.peerName,
}) extends StatelessWidget {
  final bool isVisible;
  final String peerName;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return AnimatedSwitcher(
      duration: AppMotion.resolveDuration(context, AppMotion.medium),
      switchInCurve: AppMotion.easeOut,
      switchOutCurve: AppMotion.easeOutReverse,
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: animation,
        alignment: AlignmentDirectional.bottomStart,
        child: FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: AppMotion.enterScale,
              end: 1.0,
            ).animate(animation),
            alignment: Alignment.bottomLeft,
            child: child,
          ),
        ),
      ),
      child: isVisible
          ? Padding(
              key: const ValueKey<bool>(true),
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: AppChatTypingIndicator(
                bubbleColor: colors.surfaceContainerHighest,
                dotColor: colors.onSurfaceVariant,
                semanticLabel: '$peerName is typing',
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.xl),
                  topRight: Radius.circular(AppRadius.xl),
                  bottomLeft: Radius.circular(6),
                  bottomRight: Radius.circular(AppRadius.xl),
                ),
              ),
            )
          : const SizedBox(key: ValueKey<bool>(false), width: double.infinity),
    );
  }
}
