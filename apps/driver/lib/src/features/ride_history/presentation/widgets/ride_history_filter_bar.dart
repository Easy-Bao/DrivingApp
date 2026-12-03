import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

enum DriverTripHistoryFilter {
  all,
  completed,
  cancelled;

  /// The status the server filters by, or null for every trip.
  String? get serverStatus => switch (this) {
    all => null,
    completed => 'completed',
    cancelled => 'cancelled',
  };
}

/// Searches trips by place or booking reference.
class const TripHistorySearchField({
  super.key,
  required this.controller,
  required this.onChanged,
  required this.onCleared,
}) extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onCleared;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        key: const ValueKey<String>('driver-trips-search'),
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        maxLength: 64,
        decoration: InputDecoration(
          hintText: 'Search place or booking reference',
          counterText: '',
          isDense: true,
          prefixIcon: Icon(
            LucideIcons.search,
            size: 18,
            color: colorScheme.onSurfaceVariant,
          ),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: () {
                    controller.clear();
                    onCleared();
                  },
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
        ),
      ),
    );
  }
}

class const TripHistoryFilterBar({
  super.key,
  required this.selectedFilter,
  required this.onSelected,
}) extends StatelessWidget {
  final DriverTripHistoryFilter selectedFilter;
  final ValueChanged<DriverTripHistoryFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return AppSegmentedTabBar<DriverTripHistoryFilter>(
      selectedValue: selectedFilter,
      onSelected: onSelected,
      indicatorKey: 'driver-trips-filter-indicator',
      itemKeyPrefix: 'driver-trips-filter',
      options: const [
        AppSegmentedTabOption(
          value: DriverTripHistoryFilter.all,
          label: 'All',
          keySuffix: 'all',
        ),
        AppSegmentedTabOption(
          value: DriverTripHistoryFilter.completed,
          label: 'Completed',
          keySuffix: 'completed',
        ),
        AppSegmentedTabOption(
          value: DriverTripHistoryFilter.cancelled,
          label: 'Canceled',
          keySuffix: 'cancelled',
        ),
      ],
    );
  }
}
