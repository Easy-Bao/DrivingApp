import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Grows the peer typing bubble in from the newest edge of the conversation
/// and folds it away again, so the messages above glide instead of jumping.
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
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: animation,
        alignment: AlignmentDirectional.bottomStart,
        child: FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.85, end: 1).animate(animation),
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
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(6),
                  bottomRight: Radius.circular(20),
                ),
              ),
            )
          : const SizedBox(key: ValueKey<bool>(false), width: double.infinity),
    );
  }
}
