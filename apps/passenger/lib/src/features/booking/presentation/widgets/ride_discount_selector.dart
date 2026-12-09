import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_discount.dart';

class const RideDiscountSelector({
  super.key,
  required this.selectedDiscount,
  required this.onDiscountSelected,
}) extends StatelessWidget {
  final FareDiscount selectedDiscount;
  final ValueChanged<FareDiscount> onDiscountSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - AppSpacing.sm) / 2;
        return Theme(
          data: Theme.of(context).copyWith(
            splashFactory: NoSplash.splashFactory,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
          ),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final discount in FareDiscount.values)
                SizedBox(
                  width: width,
                  child: ChoiceChip(
                    key: ValueKey('fare-discount-${discount.name}'),
                    elevation: 0,
                    pressElevation: 0,
                    label: SizedBox(
                      width: double.infinity,
                      child: Text(discount.label, textAlign: TextAlign.center),
                    ),
                    selected: selectedDiscount == discount,
                    onSelected: (_) => onDiscountSelected(discount),
                    selectedColor: colors.primary,
                    backgroundColor: colors.surfaceContainerLowest,
                    side: BorderSide(
                      color: selectedDiscount == discount
                          ? colors.primary
                          : colors.outlineVariant,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    labelStyle: context.textStyles.titleSmall?.copyWith(
                      color: selectedDiscount == discount
                          ? colors.onPrimary
                          : colors.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 14,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
