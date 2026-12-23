import 'package:design_system/design_system.dart';
import 'package:driver/src/core/vehicle/vehicle_types.dart';
import 'package:material_ui/material_ui.dart';

class const VehicleTypeChoice({
  super.key,
  required this.selected,
  required this.onSelected,
  this.errorText,
  this.focusNode,
}) extends StatelessWidget {
  final String? selected;
  final ValueChanged<String>? onSelected;
  final String? errorText;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, type) in driverVehicleTypes.indexed) ...[
        if (index > 0) const SizedBox(height: AppSpacing.sm),
        _VehicleTypeOption(
          key: ValueKey<String>('driver-signup-vehicleType-$type'),
          type: type,
          isSelected: type == selected,
          hasError: errorText != null,
          focusNode: index == 0 ? focusNode : null,
          onTap: onSelected == null ? null : () => onSelected!(type),
        ),
      ],
      if (errorText case final errorText?) ...[
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
          child: Semantics(
            liveRegion: true,
            child: Text(
              errorText,
              style: context.textStyles.bodySmall?.copyWith(
                color: context.colorScheme.error,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class const _VehicleTypeOption({
  super.key,
  required this.type,
  required this.isSelected,
  required this.hasError,
  required this.focusNode,
  required this.onTap,
}) extends StatelessWidget {
  final String type;
  final bool isSelected;
  final bool hasError;
  final FocusNode? focusNode;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final borderColor = isSelected
        ? colors.primary
        : hasError
        ? colors.error
        : colors.outlineVariant;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      enabled: onTap != null,
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: borderColor, width: isSelected ? 1.5 : 1),
        ),
        child: InkWell(
          focusNode: focusNode,
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.controlHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  if (AppVehiclePicture.of(type, width: 56)
                      case final picture?) ...[
                    picture,
                    const SizedBox(width: AppSpacing.lg),
                  ],
                  Expanded(
                    child: Text(type, style: context.textStyles.bodyLarge),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppIcon(
                    isSelected ? AppIcons.checkCircle : AppIcons.circleEmpty,
                    size: 20,
                    color: isSelected ? colors.primary : colors.outline,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
