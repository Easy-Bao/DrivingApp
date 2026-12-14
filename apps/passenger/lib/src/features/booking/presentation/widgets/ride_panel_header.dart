import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class RidePanelHeader extends StatelessWidget {
  const RidePanelHeader({
    super.key,
    required this.title,
    required this.details,
    required this.onClose,
    this.closeKey,
  });

  final String title;
  final String details;
  final VoidCallback onClose;
  final Key? closeKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Transform.translate(
          offset: const Offset(-4, -4),
          child: IconButton(
            key: closeKey,
            onPressed: onClose,
            tooltip: 'Back to trip summary',
            constraints: const BoxConstraints.tightFor(
              width: AppSize.minimumTouchTarget,
              height: AppSize.minimumTouchTarget,
            ),
            padding: EdgeInsets.zero,
            style:
                AppQuietInteraction.iconButtonStyle(
                  colors,
                  foregroundColor: colors.onSurface,
                  shape: const CircleBorder(),
                ).copyWith(
                  backgroundColor: WidgetStatePropertyAll(
                    colors.surfaceContainerLow,
                  ),
                  fixedSize: const WidgetStatePropertyAll(Size.square(40)),
                  minimumSize: const WidgetStatePropertyAll(Size.square(40)),
                ),
            icon: AppIcon(
              AppIcons.arrowLeft,
              color: colors.onSurface,
              size: 18,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: context.textStyles.titleLarge?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  details,
                  style: context.textStyles.bodyMedium?.tabular.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
