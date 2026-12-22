import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const MapPinBottomSheet({
  super.key,
  required this.locationLabel,
  required this.confirmationLabel,
  required this.address,
  required this.subAddress,
  required this.isGeocoding,
  this.isLocatingCurrent = false,
  this.helperText,
  required this.onUseCurrentLocation,
  required this.onConfirm,
}) extends StatelessWidget {
  final String locationLabel;
  final String confirmationLabel;
  final String address;
  final String subAddress;
  final bool isGeocoding;
  final bool isLocatingCurrent;
  final String? helperText;
  final VoidCallback onUseCurrentLocation;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;
    final isBusy = isGeocoding || isLocatingCurrent;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              end: AppLayout.pagePadding,
              bottom: AppSpacing.md,
            ),
            child: _LocateButton(
              isLocating: isLocatingCurrent,
              onPressed: onUseCurrentLocation,
            ),
          ),
        ),
        AppBottomSheetContainer(
          showShadow: true,
          showDragHandle: false,
          backgroundColor: colors.surface,
          padding: const EdgeInsets.fromLTRB(
            AppLayout.pagePadding,
            AppSpacing.lg,
            AppLayout.pagePadding,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    locationLabel,
                    style: textStyles.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (helperText case final hint? when hint.isNotEmpty) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        hint,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textStyles.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Semantics(
                liveRegion: true,
                child: Text(
                  address,
                  key: const ValueKey<String>('map-pin-address'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textStyles.titleLarge?.copyWith(
                    color: isGeocoding
                        ? colors.onSurfaceVariant
                        : colors.onSurface,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              AnimatedSize(
                duration: AppMotion.resolveDuration(context, AppMotion.fast),
                curve: AppMotion.easeOut,
                alignment: Alignment.topLeft,
                child: subAddress.isNotEmpty
                    ? Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subAddress,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyles.bodySmall?.tabular.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const ValueKey<String>('map-pin-confirm'),
                onPressed: isBusy ? null : onConfirm,
                style: AppQuietInteraction.filledButtonStyle(context)
                    .copyWith(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                child: Text(
                  confirmationLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class const _LocateButton({required this.isLocating, required this.onPressed})
    extends StatelessWidget {
  final bool isLocating;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Tooltip(
      message: 'Use my current location',
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: 'Use my current location',
        onTap: isLocating ? null : onPressed,
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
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
            key: const ValueKey<String>('map-pin-locate'),
            color: colors.surface,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: isLocating ? null : onPressed,
              enableFeedback: false,
              splashFactory: NoSplash.splashFactory,
              overlayColor: AppQuietInteraction.focusOverlay(colors.primary),
              child: SizedBox.square(
                dimension: AppSize.minimumTouchTarget,
                child: Center(
                  child: isLocating
                      ? SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.onSurface,
                          ),
                        )
                      : AppIcon(
                          AppIcons.locate,
                          size: 20,
                          color: colors.onSurface,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
