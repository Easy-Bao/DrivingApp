import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place_defaults.dart';
import 'package:passenger/src/features/saved_places/presentation/widgets/saved_place_icon.dart';

class SavedPlaceQuickActions extends StatelessWidget {
  const SavedPlaceQuickActions({
    required this.places,
    required this.onPlaceTap,
    required this.onAddPlace,
    this.onPlaceLongPress,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final List<SavedPlace> places;
  final ValueChanged<SavedPlace> onPlaceTap;
  final ValueChanged<SavedPlace>? onPlaceLongPress;
  final VoidCallback onAddPlace;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final defaultIndex = defaultSavedPlaceIndex(places);
    final orderedPlaces = [
      if (defaultIndex >= 0) places[defaultIndex],
      for (var index = 0; index < places.length; index++)
        if (index != defaultIndex) places[index],
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          for (var index = 0; index < orderedPlaces.length; index++) ...[
            Semantics(
              button: true,
              label: 'Saved place ${orderedPlaces[index].label}',
              hint: onPlaceLongPress == null
                  ? 'Sets this as your destination'
                  : 'Sets this as your destination. Long press for options',
              onTap: () => onPlaceTap(orderedPlaces[index]),
              onLongPress: onPlaceLongPress == null
                  ? null
                  : () => onPlaceLongPress!(orderedPlaces[index]),
              excludeSemantics: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  enableFeedback: false,
                  splashFactory: NoSplash.splashFactory,
                  overlayColor: AppQuietInteraction.focusOverlay(
                    context.colorScheme.primary,
                  ),
                  onTap: () => onPlaceTap(orderedPlaces[index]),
                  onLongPress: onPlaceLongPress == null
                      ? null
                      : () => onPlaceLongPress!(orderedPlaces[index]),
                  child: _SavedPlaceChip(place: orderedPlaces[index]),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          _AddPlaceChip(onTap: onAddPlace),
        ],
      ),
    );
  }
}

class _SavedPlaceChip extends StatelessWidget {
  const _SavedPlaceChip({required this.place});
  static const _maximumLabelWidth = 180.0;

  final SavedPlace place;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.minimumTouchTarget),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            savedPlaceIconFromName(place.iconName),
            size: 18,
            color: colors.onSurface,
          ),
          const SizedBox(width: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maximumLabelWidth),
            child: Text(
              place.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.labelLarge?.copyWith(
                color: colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddPlaceChip extends StatelessWidget {
  const _AddPlaceChip({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Semantics(
      button: true,
      label: 'Add saved place',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          overlayColor: AppQuietInteraction.focusOverlay(colors.primary),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSize.minimumTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: Colors.transparent,
              border: Border.all(color: colors.outlineVariant),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(AppIcons.plus, size: 18, color: colors.onSurface),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Add place',
                  style: context.textStyles.labelLarge?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
