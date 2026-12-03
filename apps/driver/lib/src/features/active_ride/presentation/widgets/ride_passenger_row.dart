import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

class const RidePassengerRow({
  super.key,
  required this.name,
  required this.subtitle,
  required this.unreadCount,
  required this.onChat,
  this.onCall,
}) extends StatelessWidget {
  final String name;
  final String subtitle;
  final int unreadCount;
  final VoidCallback onChat;

  /// Shown only when the passenger can be called.
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final actionStyle =
        IconButton.styleFrom(
          minimumSize: const Size.square(48),
          backgroundColor: colorScheme.surfaceContainerLowest,
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: colorScheme.outlineVariant),
          shape: const CircleBorder(),
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
        ).copyWith(
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return colorScheme.primary.withValues(alpha: 0.12);
            }
            return Colors.transparent;
          }),
        );

    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLowest,
              shape: BoxShape.circle,
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            alignment: Alignment.center,
            child: Icon(
              LucideIcons.user_round,
              size: 18,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: textStyles.titleSmall?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: textStyles.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (onCall case final onCall?) ...[
          const SizedBox(width: AppSpacing.sm),
          IconButton(
            tooltip: 'Call passenger',
            onPressed: onCall,
            style: actionStyle,
            icon: const Icon(LucideIcons.phone, size: 18),
          ),
        ],
        const SizedBox(width: AppSpacing.sm),
        Badge(
          isLabelVisible: unreadCount > 0,
          label: Text('$unreadCount'),
          child: IconButton(
            tooltip: 'Chat with passenger',
            onPressed: onChat,
            style: actionStyle,
            icon: const Icon(LucideIcons.message_circle, size: 18),
          ),
        ),
      ],
    );
  }
}
