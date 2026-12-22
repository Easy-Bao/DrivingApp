import 'package:design_system/design_system.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';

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
              child: _FloatingSurface(
                radius: AppRadius.pill,
                child: SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      const SizedBox(width: 14),
                      ExcludeSemantics(
                        child: AppIcon(
                          AppIcons.search,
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
                          icon: const AppIcon(AppIcons.close, size: 16),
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
          _FloatingSurface(
            key: const ValueKey<String>('map-pin-saved-place-results'),
            radius: AppRadius.lg,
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
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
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
                const AppIconTile(AppIcons.pin),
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
                        style: textStyles.bodyLarge?.copyWith(
                          color: colors.onSurface,
                          fontWeight: AppFontWeight.strong,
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

class const _FloatingSurface({
  super.key,
  required this.radius,
  required this.child,
}) extends StatelessWidget {
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: const [
          BoxShadow(
            color: AppPalette.keyShadow,
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
          BoxShadow(
            color: AppPalette.ambientShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: context.colorScheme.surface,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}
