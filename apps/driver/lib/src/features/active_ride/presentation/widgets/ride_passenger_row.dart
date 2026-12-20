import 'package:design_system/design_system.dart';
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
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final actionStyle =
        AppQuietInteraction.iconButtonStyle(
          colorScheme,
          shape: const CircleBorder(),
        ).copyWith(
          minimumSize: const WidgetStatePropertyAll(
            Size.square(AppSize.minimumTouchTarget),
          ),
          backgroundColor: WidgetStatePropertyAll(
            colorScheme.surfaceContainerLowest,
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: colorScheme.outlineVariant),
          ),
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
            child: AppIcon(
              AppIcons.account,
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
                  fontWeight: FontWeight.w500,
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
            icon: const AppIcon(AppIcons.phone, size: 18),
          ),
        ],
        const SizedBox(width: AppSpacing.sm),
        Badge(
          isLabelVisible: unreadCount > 0,
          label: Semantics(
            label: '$unreadCount unread',
            excludeSemantics: true,
            child: Text(
              '$unreadCount',
              style: textStyles.labelSmall?.tabular.copyWith(
                color: context.colorScheme.onError,
              ),
            ),
          ),
          child: IconButton(
            tooltip: 'Chat with passenger',
            onPressed: onChat,
            style: actionStyle,
            icon: const AppIcon(AppIcons.messageCircle, size: 18),
          ),
        ),
      ],
    );
  }
}
