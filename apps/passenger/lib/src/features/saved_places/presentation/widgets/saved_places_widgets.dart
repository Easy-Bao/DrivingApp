import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';

const double _tileIconSize = 36;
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
    showDragHandle: false,
    backgroundColor: Colors.transparent,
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
            Text(
              place.label,
              style: textStyles.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: colorScheme.onSurface,
              ),
            ),
            if (place.savedAddress case final savedAddress?
                when savedAddress.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                savedAddress,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textStyles.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            if (!place.isDefault) ...[
              const _SavedPlacesDivider(),
              _SavedPlaceSheetAction(
                title: 'Show on Home',
                onTap: () => closeThen(sheetContext, onSetDefault),
              ),
            ],
            if (onEditDetails != null) ...[
              const _SavedPlacesDivider(),
              _SavedPlaceSheetAction(
                title: 'Edit details',
                onTap: () => closeThen(sheetContext, onEditDetails),
              ),
            ],
            const _SavedPlacesDivider(),
            _SavedPlaceSheetAction(
              title: 'Change location',
              onTap: () => closeThen(sheetContext, onChangeLocation),
            ),
            const _SavedPlacesDivider(),
            _SavedPlaceSheetAction(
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

/// A titled card of saved place rows separated by inset dividers.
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
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        AppSurfaceCard(
          color: colorScheme.surfaceContainerLowest,
          padding: EdgeInsets.zero,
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
  /// Keys the row when set, so renaming a place keeps its row.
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
            color: isConfigured
                ? colorScheme.surfaceContainerHighest
                : Colors.transparent,
            shape: BoxShape.circle,
            border: isConfigured
                ? null
                : Border.all(color: colorScheme.outlineVariant),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 17,
            color: isConfigured
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: isConfigured
            ? null
            : Text(
                'Add',
                style: textStyles.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.primary,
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
                      fontWeight: FontWeight.w600,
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
    return Semantics(
      button: true,
      label: 'Add a place',
      excludeSemantics: true,
      child: _SavedPlaceRow(
        key: const ValueKey<String>('saved-places-add-button'),
        onTap: onTap,
        leading: Icon(LucideIcons.plus, size: 18, color: colorScheme.primary),
        child: Text(
          'Add a place',
          style: context.textStyles.titleSmall?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: colorScheme.primary,
          ),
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
    final focusColor = context.colorScheme.primary.withValues(alpha: 0.12);
    return InkWell(
      onTap: onTap,
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? focusColor
            : Colors.transparent,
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Text(
        'On Home',
        style: context.textStyles.labelSmall?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class const _SavedPlaceSheetAction({
  required this.title,
  this.isDestructive = false,
  required this.onTap,
}) extends StatelessWidget {
  final String title;
  final bool isDestructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final foregroundColor = isDestructive
        ? colorScheme.error
        : colorScheme.onSurface;

    return InkWell(
      onTap: onTap,
      enableFeedback: false,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? foregroundColor.withValues(alpha: 0.12)
            : Colors.transparent,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSize.minimumTouchTarget + 8,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            title,
            style: context.textStyles.titleSmall?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: foregroundColor,
            ),
          ),
        ),
      ),
    );
  }
}
