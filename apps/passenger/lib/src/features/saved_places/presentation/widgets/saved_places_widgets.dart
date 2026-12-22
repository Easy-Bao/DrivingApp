import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';
import 'package:passenger/src/features/saved_places/presentation/widgets/saved_place_icon.dart';

Future<void> showSavedPlaceOptionsSheet(
  BuildContext context, {
  required SavedPlace place,
  required VoidCallback onSetDefault,
  required VoidCallback onChangeLocation,
  required VoidCallback onRemove,
  VoidCallback? onEditDetails,
}) {
  final colorScheme = context.colorScheme;
  final textStyles = context.textStyles;

  void closeThen(BuildContext sheetContext, VoidCallback action) {
    Navigator.of(sheetContext).pop();
    action();
  }

  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: AnimationStyle(
      duration: AppMotion.resolveDuration(context, AppMotion.sheet),
      reverseDuration: AppMotion.resolveDuration(
        context,
        AppMotion.routeReverse,
      ),
      curve: AppMotion.drawer,
      reverseCurve: AppMotion.drawerReverse,
    ),
    builder: (sheetContext) {
      return AppBottomSheetContainer(
        padding: const EdgeInsets.fromLTRB(
          AppLayout.pagePadding,
          AppSpacing.md,
          AppLayout.pagePadding,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AppIconTile(savedPlaceIconFromName(place.iconName)),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Semantics(
                              header: true,
                              child: Text(
                                place.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textStyles.titleMedium?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                          if (place.isDefault) ...[
                            const SizedBox(width: AppSpacing.sm),
                            const _OnHomeBadge(),
                          ],
                        ],
                      ),
                      if (place.savedAddress case final savedAddress?
                          when savedAddress.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          savedAddress,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textStyles.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.38,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (!place.isDefault) ...[
              _SavedPlaceSheetAction(
                icon: AppIcons.home,
                title: 'Show on Home',
                onTap: () => closeThen(sheetContext, onSetDefault),
              ),
            ],
            if (onEditDetails != null) ...[
              _SavedPlaceSheetAction(
                icon: AppIcons.pencil,
                title: 'Edit details',
                onTap: () => closeThen(sheetContext, onEditDetails),
              ),
            ],
            _SavedPlaceSheetAction(
              icon: AppIcons.pin,
              title: 'Change location',
              onTap: () => closeThen(sheetContext, onChangeLocation),
            ),
            _SavedPlaceSheetAction(
              icon: AppIcons.trash,
              title: 'Remove',
              isDestructive: true,
              onTap: () => closeThen(sheetContext, onRemove),
            ),
          ],
        ),
      );
    },
  );
}

class const SavedPlacesSection({
  super.key,
  required this.title,
  required this.children,
}) extends StatelessWidget {
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title),
        const SizedBox(height: AppSpacing.xs),
        ...children,
      ],
    );
  }
}

class const SavedPlaceTile({
  super.key,
  this.placeId,
  required this.icon,
  required this.label,
  required this.address,
  required this.isConfigured,
  required this.isDefault,
  required this.onTap,
}) extends StatelessWidget {
  final String? placeId;
  final IconData icon;
  final String label;
  final String address;
  final bool isConfigured;
  final bool isDefault;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    return Semantics(
      button: true,
      label: [label, if (isDefault) 'Shown on Home', address].join(', '),
      excludeSemantics: true,
      child: _SavedPlaceRow(
        key: ValueKey<String>('saved-place-${placeId ?? label}'),
        onTap: onTap,
        leading: AppIconTile(
          icon,
          color: isConfigured ? null : colorScheme.onSurfaceVariant,
        ),
        trailing: isConfigured
            ? AppIcon(
                AppIcons.ellipsis,
                size: 20,
                color: colorScheme.onSurfaceVariant,
              )
            : Text(
                'Add',
                style: textStyles.labelLarge?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyles.bodyLarge?.copyWith(
                      fontWeight: AppFontWeight.strong,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                if (isDefault) ...[
                  const SizedBox(width: AppSpacing.sm),
                  const _OnHomeBadge(),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Text(
              address,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyles.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const SavedPlacesAddTile({super.key, required this.onTap})
    extends StatelessWidget {
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return Semantics(
      button: true,
      label: 'Add a place',
      excludeSemantics: true,
      child: _SavedPlaceRow(
        key: const ValueKey<String>('saved-places-add-button'),
        onTap: onTap,
        leading: const AppIconTile(AppIcons.plus),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add a place',
              style: textStyles.bodyLarge?.copyWith(
                fontWeight: AppFontWeight.strong,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Pin a favorite spot for quicker booking',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyles.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _SavedPlaceRow({
  super.key,
  required this.onTap,
  required this.leading,
  required this.child,
  this.trailing,
}) extends StatelessWidget {
  final VoidCallback onTap;
  final Widget leading;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        overlayColor: AppQuietInteraction.focusOverlay(
          context.colorScheme.primary,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSize.minimumTouchTarget + AppSpacing.lg,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Row(
              children: [
                leading,
                const SizedBox(width: AppSpacing.lg),
                Expanded(child: child),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  trailing,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _OnHomeBadge() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        'On Home',
        style: context.textStyles.labelSmall?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
    );
  }
}

class const _SavedPlaceSheetAction({
  required this.icon,
  required this.title,
  this.isDestructive = false,
  required this.onTap,
}) extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool isDestructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final foregroundColor = isDestructive
        ? colorScheme.error
        : colorScheme.onSurface;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        overlayColor: AppQuietInteraction.focusOverlay(foregroundColor),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSize.minimumTouchTarget + 8,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: AppIcon(icon, size: 24, color: foregroundColor),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Text(
                    title,
                    style: context.textStyles.bodyLarge?.copyWith(
                      color: foregroundColor,
                    ),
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
