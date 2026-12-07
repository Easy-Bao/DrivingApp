import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

class const SavedPlaceIconOption({
  required this.name,
  required this.label,
  required this.icon,
}) {
  final String name;
  final String label;
  final IconData icon;
}

class const SavedPlacePreset({
  required this.name,
  required this.label,
  required this.iconName,
  required this.icon,
}) {
  final String name;
  final String label;
  final String iconName;
  final IconData icon;
}

const List<SavedPlaceIconOption> savedPlaceIconOptions = <SavedPlaceIconOption>[
  SavedPlaceIconOption(
    name: 'heart',
    label: 'Favorite',
    icon: LucideIcons.heart,
  ),
  SavedPlaceIconOption(name: 'house', label: 'Home', icon: LucideIcons.house),
  SavedPlaceIconOption(
    name: 'briefcase',
    label: 'Work',
    icon: LucideIcons.briefcase,
  ),
  SavedPlaceIconOption(name: 'users', label: 'Family', icon: LucideIcons.users),
  SavedPlaceIconOption(
    name: 'graduation_cap',
    label: 'School',
    icon: LucideIcons.graduation_cap,
  ),
  SavedPlaceIconOption(
    name: 'dumbbell',
    label: 'Gym',
    icon: LucideIcons.dumbbell,
  ),
  SavedPlaceIconOption(name: 'coffee', label: 'Cafe', icon: LucideIcons.coffee),
  SavedPlaceIconOption(name: 'store', label: 'Store', icon: LucideIcons.store),
  SavedPlaceIconOption(
    name: 'shopping_cart',
    label: 'Market',
    icon: LucideIcons.shopping_cart,
  ),
  SavedPlaceIconOption(name: 'star', label: 'Starred', icon: LucideIcons.star),
  SavedPlaceIconOption(
    name: 'map_pin',
    label: 'Pinned',
    icon: LucideIcons.map_pin,
  ),
];

const List<SavedPlacePreset> savedPlaceQuickPresets = <SavedPlacePreset>[
  SavedPlacePreset(
    name: 'home',
    label: 'Home',
    iconName: 'house',
    icon: LucideIcons.house,
  ),
  SavedPlacePreset(
    name: 'work',
    label: 'Work',
    iconName: 'briefcase',
    icon: LucideIcons.briefcase,
  ),
  SavedPlacePreset(
    name: 'school',
    label: 'School',
    iconName: 'graduation_cap',
    icon: LucideIcons.graduation_cap,
  ),
  SavedPlacePreset(
    name: 'gym',
    label: 'Gym',
    iconName: 'dumbbell',
    icon: LucideIcons.dumbbell,
  ),
  SavedPlacePreset(
    name: 'cafe',
    label: 'Cafe',
    iconName: 'coffee',
    icon: LucideIcons.coffee,
  ),
  SavedPlacePreset(
    name: 'market',
    label: 'Market',
    iconName: 'shopping_cart',
    icon: LucideIcons.shopping_cart,
  ),
];

class SavedPlaceFieldLabel extends StatelessWidget {
  const SavedPlaceFieldLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Semantics(
        header: true,
        child: Text(
          label.toUpperCase(),
          style: context.textStyles.labelSmall?.copyWith(
            color: context.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.9,
          ),
        ),
      ),
    );
  }
}

class SavedPlaceLocationPreviewCard extends StatelessWidget {
  const SavedPlaceLocationPreviewCard({
    super.key,
    required this.previewTitle,
    required this.addressLabel,
    required this.selectedIcon,
    required this.isLoadingLocation,
    required this.isLocationPinned,
    required this.mapContent,
    required this.onAdjustPin,
  });

  final String previewTitle;
  final String addressLabel;
  final IconData selectedIcon;
  final bool isLoadingLocation;
  final bool isLocationPinned;
  final Widget mapContent;
  final VoidCallback onAdjustPin;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    return AppSurfaceCard(
      key: const ValueKey<String>('add-place-location-card'),
      color: colorScheme.surfaceContainerLowest,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg - 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 184,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                ),
                child: isLocationPinned && !isLoadingLocation
                    ? Semantics(
                        button: true,
                        label: 'Adjust pin on map',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onAdjustPin,
                          child: mapContent,
                        ),
                      )
                    : mapContent,
              ),
            ),
            Divider(
              height: 1,
              thickness: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.7),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 14,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: AppMotion.resolveDuration(
                      context,
                      AppMotion.fast,
                    ),
                    curve: AppMotion.easeOut,
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isLocationPinned
                          ? colorScheme.primaryContainer
                          : colorScheme.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: ExcludeSemantics(
                      child: Icon(
                        isLocationPinned
                            ? selectedIcon
                            : LucideIcons.map_pin_off,
                        size: 18,
                        color: isLocationPinned
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurfaceVariant,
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
                          previewTitle,
                          key: const ValueKey<String>(
                            'add-place-preview-title',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyles.titleSmall?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          addressLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textStyles.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.38,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!isLoadingLocation) ...[
              Divider(
                height: 1,
                thickness: 1,
                indent: AppSpacing.lg,
                endIndent: AppSpacing.lg,
                color: colorScheme.outlineVariant.withValues(alpha: 0.65),
              ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: const ValueKey<String>('add-place-adjust-pin'),
                  onTap: onAdjustPin,
                  enableFeedback: false,
                  splashFactory: NoSplash.splashFactory,
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  overlayColor: AppQuietInteraction.focusOverlay(
                    colorScheme.primary,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSize.minimumTouchTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              LucideIcons.map_pin,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              isLocationPinned ? 'Adjust pin' : 'Pick on map',
                              style: textStyles.labelLarge?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          ExcludeSemantics(
                            child: Icon(
                              LucideIcons.chevron_right,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SavedPlaceNameCard extends StatelessWidget {
  const SavedPlaceNameCard({
    super.key,
    required this.controller,
    required this.hasText,
    required this.nameError,
    required this.canSave,
    required this.availablePresets,
    required this.selectedPresetName,
    required this.onSubmitted,
    required this.onClear,
    required this.onPresetSelected,
  });

  final TextEditingController controller;
  final bool hasText;
  final String? nameError;
  final bool canSave;
  final List<SavedPlacePreset> availablePresets;
  final String? selectedPresetName;
  final VoidCallback onSubmitted;
  final VoidCallback onClear;
  final ValueChanged<SavedPlacePreset> onPresetSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    return AppSurfaceCard(
      key: const ValueKey<String>('add-place-name-card'),
      color: colorScheme.surfaceContainerLowest,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Place name',
            style: textStyles.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            key: const ValueKey<String>('add-place-name-field'),
            controller: controller,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (canSave) onSubmitted();
            },
            style: textStyles.bodyLarge?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w400,
            ),
            decoration: InputDecoration(
              hintText: "e.g. Mom's house, Gym, School",
              hintStyle: textStyles.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              filled: true,
              fillColor: colorScheme.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md + 2,
                vertical: 14,
              ),
              suffixIcon: hasText
                  ? IconButton(
                      key: const ValueKey<String>('add-place-clear-name'),
                      tooltip: 'Clear name',
                      onPressed: onClear,
                      style: AppQuietInteraction.iconButtonStyle(
                        colorScheme,
                        foregroundColor: colorScheme.onSurfaceVariant,
                      ),
                      icon: const Icon(LucideIcons.x, size: 16),
                    )
                  : null,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide(
                  color: nameError != null
                      ? colorScheme.error
                      : colorScheme.outlineVariant,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide(
                  color: nameError != null
                      ? colorScheme.error
                      : colorScheme.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          if (nameError case final error?)
            Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: ExcludeSemantics(
                      child: Icon(
                        LucideIcons.circle_alert,
                        size: 14,
                        color: colorScheme.error,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      error,
                      style: textStyles.labelMedium?.copyWith(
                        color: colorScheme.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              'Shown on your Home shortcuts and Saved places.',
              style: textStyles.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          if (availablePresets.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Quick labels',
              style: textStyles.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final preset in availablePresets)
                  _QuickLabelChip(
                    preset: preset,
                    isSelected: selectedPresetName == preset.name,
                    onTap: () => onPresetSelected(preset),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickLabelChip extends StatelessWidget {
  const _QuickLabelChip({
    required this.preset,
    required this.isSelected,
    required this.onTap,
  });

  final SavedPlacePreset preset;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final duration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Semantics(
      button: true,
      selected: isSelected,
      label: preset.label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: ValueKey<String>('add-place-preset-${preset.name}'),
          onTap: onTap,
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          overlayColor: AppQuietInteraction.focusOverlay(colorScheme.primary),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: AnimatedContainer(
            duration: duration,
            curve: AppMotion.easeOut,
            constraints: const BoxConstraints(
              minHeight: AppSize.minimumTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: isSelected ? colorScheme.primary : colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: isSelected
                    ? colorScheme.primary
                    : colorScheme.outlineVariant,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    preset.icon,
                    size: 14,
                    color: isSelected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  preset.label,
                  style: context.textStyles.labelMedium?.copyWith(
                    color: isSelected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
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

class SavedPlaceIconPicker extends StatelessWidget {
  const SavedPlaceIconPicker({
    super.key,
    required this.selectedIcon,
    required this.animationDuration,
    required this.onSelected,
  });

  final IconData selectedIcon;
  final Duration animationDuration;
  final ValueChanged<IconData> onSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    return AppSurfaceCard(
      color: colorScheme.surfaceContainerLowest,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth < 310
              ? 3
              : constraints.maxWidth >= 460
              ? 6
              : 4;
          const spacing = AppSpacing.sm;
          final tileWidth =
              (constraints.maxWidth - (spacing * (columns - 1))) / columns;

          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final option in savedPlaceIconOptions)
                SizedBox(
                  width: tileWidth,
                  child: Semantics(
                    button: true,
                    selected: selectedIcon == option.icon,
                    label: option.label,
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        key: ValueKey<String>('add-place-icon-${option.name}'),
                        onTap: () => onSelected(option.icon),
                        enableFeedback: false,
                        splashFactory: NoSplash.splashFactory,
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        hoverColor: Colors.transparent,
                        overlayColor: AppQuietInteraction.focusOverlay(
                          colorScheme.primary,
                          alpha: 0.14,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: AnimatedContainer(
                          duration: animationDuration,
                          curve: AppMotion.easeOut,
                          constraints: const BoxConstraints(minHeight: 72),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: AppSpacing.sm + 2,
                          ),
                          decoration: BoxDecoration(
                            color: selectedIcon == option.icon
                                ? colorScheme.primaryContainer.withValues(
                                    alpha: 0.48,
                                  )
                                : colorScheme.surface,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(
                              color: selectedIcon == option.icon
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant.withValues(
                                      alpha: 0.7,
                                    ),
                              width: selectedIcon == option.icon ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedContainer(
                                duration: animationDuration,
                                curve: AppMotion.easeOut,
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: selectedIcon == option.icon
                                      ? colorScheme.primary
                                      : colorScheme.surfaceContainerHighest,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: ExcludeSemantics(
                                  child: Icon(
                                    option.icon,
                                    color: selectedIcon == option.icon
                                        ? colorScheme.onPrimary
                                        : colorScheme.onSurfaceVariant,
                                    size: 17,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                option.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: textStyles.labelSmall?.copyWith(
                                  color: selectedIcon == option.icon
                                      ? colorScheme.onSurface
                                      : colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class SavedPlaceSaveBar extends StatelessWidget {
  const SavedPlaceSaveBar({
    super.key,
    required this.isEditing,
    required this.canSave,
    required this.isLoadingLocation,
    required this.onSave,
  });

  final bool isEditing;
  final bool canSave;
  final bool isLoadingLocation;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 360
                ? AppLayout.pagePadding
                : AppLayout.pagePaddingWide;
            return DecoratedBox(
              decoration: BoxDecoration(
                color: context.canvasColor,
                border: Border(
                  top: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  AppSpacing.md,
                  horizontalPadding,
                  AppSpacing.lg,
                ),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!canSave && !isLoadingLocation) ...[
                          Text(
                            'Pin a location on the map to save this place.',
                            textAlign: TextAlign.center,
                            style: context.textStyles.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        FilledButton(
                          key: const ValueKey<String>('add-place-save'),
                          onPressed: canSave ? onSave : null,
                          style: AppQuietInteraction.filledButtonStyle(context),
                          child: Text(
                            isEditing ? 'Save changes' : 'Save place',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class SavedPlaceLocationUnavailableView extends StatelessWidget {
  const SavedPlaceLocationUnavailableView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLowest,
                  shape: BoxShape.circle,
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                alignment: Alignment.center,
                child: Icon(
                  LucideIcons.map_pin_off,
                  color: colorScheme.onSurfaceVariant,
                  size: 19,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            Text(
              'Location unavailable',
              style: textStyles.titleSmall?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Retry or pick a spot directly on the map.',
              textAlign: TextAlign.center,
              style: textStyles.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton.icon(
              onPressed: onRetry,
              style: AppQuietInteraction.textButtonStyle(colorScheme),
              icon: const Icon(LucideIcons.refresh_cw, size: 14),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
