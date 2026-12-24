import 'dart:async';

import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class const RidePassengerStepper({
  super.key,
  required this.count,
  required this.onChanged,
}) extends StatelessWidget {
  final int count;
  final ValueChanged<int> onChanged;

  void _changeTo(int next) {
    unawaited(HapticFeedback.selectionClick());
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final isGroup = count > 1;
    return AnimatedContainer(
      duration: AppMotion.resolveDuration(context, AppMotion.fast),
      curve: AppMotion.easeOut,
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: isGroup ? colors.onSurface : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Semantics(
                liveRegion: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Passengers',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      passengerCountLabel(count),
                      key: const ValueKey('passenger-count'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.titleSmall?.tabular.copyWith(
                        color: isGroup
                            ? colors.onSurface
                            : colors.onSurfaceVariant,
                        fontWeight: isGroup
                            ? AppFontWeight.strong
                            : AppFontWeight.regular,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _StepButton(
            key: const ValueKey('passenger-count-remove'),
            icon: AppIcons.minus,
            tooltip: 'Remove a passenger',
            onPressed: isGroup ? () => _changeTo(count - 1) : null,
          ),
          const SizedBox(width: AppSpacing.xs),
          _StepButton(
            key: const ValueKey('passenger-count-add'),
            icon: AppIcons.plus,
            tooltip: 'Add a passenger',
            onPressed: count < maxPassengersPerBooking
                ? () => _changeTo(count + 1)
                : null,
          ),
        ],
      ),
    );
  }
}

class const _StepButton({
  super.key,
  required this.icon,
  required this.tooltip,
  required this.onPressed,
}) extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style:
          AppQuietInteraction.iconButtonStyle(
            colors,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ).copyWith(
            fixedSize: const WidgetStatePropertyAll(
              Size.square(AppSize.minimumTouchTarget),
            ),
            backgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.disabled)
                  ? Colors.transparent
                  : colors.surfaceContainerLowest,
            ),
          ),
      icon: AppIcon(icon, size: 20),
    );
  }
}
