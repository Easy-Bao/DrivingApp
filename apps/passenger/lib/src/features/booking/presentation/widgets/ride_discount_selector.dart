import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_discount.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_choice_tile.dart';

class const RideDiscountSelector({
  super.key,
  required this.selectedDiscount,
  required this.onDiscountSelected,
}) extends StatelessWidget {
  final FareDiscount selectedDiscount;
  final ValueChanged<FareDiscount> onDiscountSelected;

  @override
  Widget build(BuildContext context) {
    return RideChoiceGrid(
      columns: 2,
      children: [
        for (final discount in FareDiscount.values)
          RideChoiceTile(
            key: ValueKey('fare-discount-${discount.name}'),
            label: discount.label,
            selected: selectedDiscount == discount,
            onTap: () => onDiscountSelected(discount),
          ),
      ],
    );
  }
}
