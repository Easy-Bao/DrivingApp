import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';
import 'package:passenger/src/features/saved_places/presentation/widgets/saved_place_icon.dart';

const double _tileIconSize = 40;
const double _tileIconGap = 14;
const double _tileDividerIndent = AppSpacing.lg + _tileIconSize + _tileIconGap;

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
                ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: place.isDefault
                          ? colorScheme.primaryContainer
                          : colorScheme.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      savedPlaceIconFromName(place.iconName),
                      size: 18,
                      color: place.isDefault
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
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
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: -0.2,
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
              const _SavedPlacesDivider(),
              _SavedPlaceSheetAction(
                icon: LucideIcons.house,
                title: 'Show on Home',
                onTap: () => closeThen(sheetContext, onSetDefault),
              ),
            ],
            if (onEditDetails != null) ...[
              const _SavedPlacesDivider(),
              _SavedPlaceSheetAction(
                icon: LucideIcons.pencil,
                title: 'Edit details',
                onTap: () => closeThen(sheetContext, onEditDetails),
              ),
            ],
            const _SavedPlacesDivider(),
            _SavedPlaceSheetAction(
              icon: LucideIcons.map_pin,
              title: 'Change location',
              onTap: () => closeThen(sheetContext, onChangeLocation),
            ),
            const _SavedPlacesDivider(),
            _SavedPlaceSheetAction(
              icon: LucideIcons.trash_2,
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
    final colorScheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.xs,
            bottom: AppSpacing.sm,
          ),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: context.textStyles.labelLarge?.copyWith(
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        AppSurfaceCard(
          color: colorScheme.surfaceContainerLowest,
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg - 1),
            child: Column(
              children: [
                for (var index = 0; index < children.length; index++) ...[
                  if (index > 0)
                    const _SavedPlacesDivider(indent: _tileDividerIndent),
                  children[index],
                ],
              ],
            ),
          ),
        ),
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
        leading: Container(
          decoration: BoxDecoration(
            color: !isConfigured
                ? Colors.transparent
                : isDefault
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerHighest,
            shape: BoxShape.circle,
            border: isConfigured
                ? null
                : Border.all(color: colorScheme.outlineVariant),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 18,
            color: !isConfigured
                ? colorScheme.onSurfaceVariant
                : isDefault
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurface,
          ),
        ),
        trailing: isConfigured
            ? Icon(
                LucideIcons.ellipsis,
                size: 17,
                color: colorScheme.onSurfaceVariant,
              )
            : Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'Add',
                  style: textStyles.labelMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colorScheme.onPrimaryContainer,
                  ),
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
                    style: textStyles.titleSmall?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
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
        leading: Container(
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withValues(alpha: 0.75),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            LucideIcons.plus,
            size: 18,
            color: colorScheme.onPrimaryContainer,
          ),
        ),
        trailing: Icon(
          LucideIcons.chevron_right,
          size: 17,
          color: colorScheme.onSurfaceVariant,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add a place',
              style: textStyles.titleSmall?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: colorScheme.primary,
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
            minHeight: AppSize.minimumTouchTarget + 16,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: _tileIconSize,
                  child: Center(child: leading),
                ),
                const SizedBox(width: _tileIconGap),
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

class const _SavedPlacesDivider({this.indent = 0}) extends StatelessWidget {
  final double indent;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: indent,
      color: context.colorScheme.outlineVariant.withValues(alpha: 0.65),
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
        color: colorScheme.primaryContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        'On Home',
        style: context.textStyles.labelSmall?.copyWith(
          color: colorScheme.onPrimaryContainer,
          fontWeight: FontWeight.w500,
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
    final badgeColor = isDestructive
        ? colorScheme.errorContainer.withValues(alpha: 0.6)
        : colorScheme.surfaceContainerHighest;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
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
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, size: 16, color: foregroundColor),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    title,
                    style: context.textStyles.titleSmall?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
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
