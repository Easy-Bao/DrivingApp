import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';

/// Floating search bar and suggestion list for pinning a saved place on the map.
class MapPinSavedPlaceSearchBar extends StatelessWidget {
  const MapPinSavedPlaceSearchBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hasQuery,
    required this.isSearching,
    required this.showResults,
    required this.results,
    required this.errorMessage,
    required this.onBack,
    required this.onClear,
    required this.onSelectPlace,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasQuery;
  final bool isSearching;
  final bool showResults;
  final List<Place> results;
  final String? errorMessage;
  final VoidCallback onBack;
  final VoidCallback onClear;
  final ValueChanged<Place> onSelectPlace;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AppMapBackButton(onPressed: onBack),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Material(
                color: colors.surface,
                elevation: 2,
                shadowColor: AppPalette.keyShadow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      const SizedBox(width: 14),
                      ExcludeSemantics(
                        child: Icon(
                          LucideIcons.search,
                          size: 18,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          key: const ValueKey<String>(
                            'map-pin-saved-place-search',
                          ),
                          controller: controller,
                          focusNode: focusNode,
                          textInputAction: TextInputAction.search,
                          style: textStyles.bodyMedium?.copyWith(
                            color: colors.onSurface,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 14,
                            ),
                            hintText: 'Search a place or move the map',
                            hintStyle: textStyles.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      if (isSearching)
                        Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.onSurface,
                            ),
                          ),
                        )
                      else if (hasQuery)
                        IconButton(
                          key: const ValueKey<String>(
                            'map-pin-saved-place-clear',
                          ),
                          tooltip: 'Clear search',
                          onPressed: onClear,
                          style: AppQuietInteraction.iconButtonStyle(
                            colors,
                            foregroundColor: colors.onSurfaceVariant,
                          ),
                          icon: const Icon(LucideIcons.x, size: 16),
                        )
                      else
                        const SizedBox(width: 12),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (showResults) ...[
          const SizedBox(height: AppSpacing.sm),
          Material(
            key: const ValueKey<String>('map-pin-saved-place-results'),
            color: colors.surface,
            elevation: 4,
            shadowColor: AppPalette.keyShadow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: BorderSide(color: colors.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: _buildResultsBody(context),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildResultsBody(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;

    if (isSearching && results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                'Searching places...',
                style: textStyles.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (errorMessage case final error?) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          error,
          style: textStyles.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
      );
    }

    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          'No matching places found. Try another search or move the map.',
          style: textStyles.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      itemCount: results.length,
      separatorBuilder: (_, _) => Divider(
        height: 1,
        thickness: 1,
        indent: 56,
        color: colors.outlineVariant.withValues(alpha: 0.65),
      ),
      itemBuilder: (context, index) {
        final place = results[index];
        final title = place.displayName.trim().isNotEmpty
            ? place.displayName.trim()
            : place.fullAddress.trim();
        final subtitle = place.fullAddress.trim();

        return InkWell(
          key: ValueKey<String>('map-pin-search-result-${place.id}'),
          onTap: () => onSelectPlace(place),
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          overlayColor: AppQuietInteraction.focusOverlay(colors.primary),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      LucideIcons.map_pin,
                      size: 15,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textStyles.titleSmall?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (subtitle.isNotEmpty && subtitle != title) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyles.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
