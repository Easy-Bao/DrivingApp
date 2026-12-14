import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_choice_tile.dart';

class const RideTipSelector({
  super.key,
  required this.selectedTipAmount,
  required this.onTipSelected,
}) extends StatelessWidget {
  static const tipOptions = [0, 10, 20, 30, 50, 100];

  final int selectedTipAmount;
  final ValueChanged<int> onTipSelected;

  String _labelFor(int amount) {
    return amount == 0 ? 'No tip' : '₱$amount';
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return RideChoiceGrid(
          columns: constraints.maxWidth < 280 ? 2 : 3,
          children: [
            for (final amount in tipOptions)
              RideChoiceTile(
                label: _labelFor(amount),
                tabular: true,
                selected: selectedTipAmount == amount,
                onTap: () => onTipSelected(amount),
              ),
          ],
        );
      },
    );
  }
}
