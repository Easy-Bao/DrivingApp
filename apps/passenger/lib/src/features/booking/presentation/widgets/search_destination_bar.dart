import 'dart:ui' show lerpDouble;

import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';

class SearchDestinationBar extends StatelessWidget {
  const SearchDestinationBar({
    super.key,
    required this.expandProgress,
    required this.mapPinFadeAnimation,
    required this.collapsedControlsFadeAnimation,
    required this.searchController,
    required this.focusNode,
    required this.onBackTap,
    required this.onOpenMapPin,
    required this.onClearSearch,
  });

  final double expandProgress;
  final Animation<double> mapPinFadeAnimation;
  final Animation<double> collapsedControlsFadeAnimation;
  final TextEditingController searchController;
  final FocusNode focusNode;
  final VoidCallback onBackTap;
  final VoidCallback onOpenMapPin;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final t = expandProgress;
    final colors = context.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: SizedBox(
          height: 52,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: (1.0 - t) * 56.0),
                  child: Hero(
                    tag: BookingRoutes.searchBarHeroTag,
                    createRectTween: (begin, end) =>
                        RectTween(begin: begin, end: end),
                    flightShuttleBuilder: _buildHeroShuttle,
                    child: Material(
                      color: colors.surface.withValues(alpha: 0),
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            Semantics(
                              button: true,
                              label: 'Back',
                              child: GestureDetector(
                                key: const ValueKey('search-destination-back'),
                                onTap: onBackTap,
                                child: SizedBox(
                                  width: AppSize.minimumTouchTarget,
                                  height: AppSize.minimumTouchTarget,
                                  child: Center(
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      transitionBuilder: (child, animation) =>
                                          ScaleTransition(
                                            scale: animation,
                                            child: child,
                                          ),
                                      child: Icon(
                                        t > 0.4
                                            ? LucideIcons.arrow_left
                                            : LucideIcons.search,
                                        key: ValueKey(t > 0.4),
                                        color: colors.onSurface,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: searchController,
                                focusNode: focusNode,
                                autofocus: false,
                                style: context.textStyles.bodyLarge?.copyWith(
                                  fontSize: 15,
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w400,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Search destination',
                                  hintStyle: context.textStyles.bodyLarge
                                      ?.copyWith(
                                        fontSize: 15,
                                        color: colors.onSurfaceVariant,
                                        fontWeight: FontWeight.w400,
                                      ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  errorBorder: InputBorder.none,
                                  focusedErrorBorder: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                            if (searchController.text.isNotEmpty)
                              Semantics(
                                button: true,
                                label: 'Clear search',
                                child: GestureDetector(
                                  onTap: onClearSearch,
                                  child: SizedBox(
                                    width: AppSize.minimumTouchTarget,
                                    height: AppSize.minimumTouchTarget,
                                    child: Center(
                                      child: Icon(
                                        LucideIcons.x,
                                        size: 18,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (t >= 0.4)
                              FadeTransition(
                                opacity: mapPinFadeAnimation,
                                child: Transform.scale(
                                  scale: ((t - 0.4) / 0.6).clamp(0.0, 1.0),
                                  child: Semantics(
                                    button: true,
                                    label: 'Pick on map',
                                    child: GestureDetector(
                                      key: const ValueKey(
                                        'search-destination-map-pin',
                                      ),
                                      onTap: onOpenMapPin,
                                      child: Material(
                                        color: colors.surface.withValues(
                                          alpha: 0,
                                        ),
                                        child: SizedBox(
                                          width: AppSize.minimumTouchTarget,
                                          height: AppSize.minimumTouchTarget,
                                          child: Center(
                                            child: Container(
                                              width: 36,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                color: colors
                                                    .surfaceContainerHighest,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                LucideIcons.map_pin,
                                                color: colors.onSurface,
                                                size: 18,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (t < 0.4)
                Positioned(
                  left: 0,
                  top: 3,
                  child: FadeTransition(
                    opacity: collapsedControlsFadeAnimation,
                    child: Transform.scale(
                      scale: (1.0 - t * 0.5).clamp(0.0, 1.0),
                      child: AppMapBackButton(onPressed: onBackTap),
                    ),
                  ),
                ),
              if (t < 0.4)
                Positioned(
                  right: 0,
                  top: 3,
                  child: FadeTransition(
                    opacity: collapsedControlsFadeAnimation,
                    child: Transform.scale(
                      scale: (1.0 - t * 0.5).clamp(0.0, 1.0),
                      child: Semantics(
                        button: true,
                        label: 'Pick on map',
                        child: GestureDetector(
                          key: const ValueKey('search-destination-map-pin'),
                          onTap: onOpenMapPin,
                          child: SizedBox(
                            width: AppSize.minimumTouchTarget,
                            height: AppSize.minimumTouchTarget,
                            child: Hero(
                              tag: BookingRoutes.mapPinHeroTag,
                              child: FittedBox(
                                child: Material(
                                  color: colors.surface.withValues(alpha: 0),
                                  child: Container(
                                    width: AppSize.minimumTouchTarget,
                                    height: AppSize.minimumTouchTarget,
                                    decoration: BoxDecoration(
                                      color: colors.surface,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: colors.outlineVariant,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: colors.onSurface.withValues(
                                            alpha: 0.08,
                                          ),
                                          blurRadius: 15,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Icon(
                                        LucideIcons.map_pin,
                                        color: colors.onSurface,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroShuttle(
    BuildContext flightContext,
    Animation<double> animation,
    HeroFlightDirection flightDirection,
    BuildContext fromHeroContext,
    BuildContext toHeroContext,
  ) {
    final colors = flightContext.colorScheme;
    final bodyLarge = flightContext.textStyles.bodyLarge;
    final otherHero =
        (flightDirection == HeroFlightDirection.push
                ? fromHeroContext.widget
                : toHeroContext.widget)
            as Hero;
    final sourceMaterial = otherHero.child;
    final isHomeSource =
        sourceMaterial is Material &&
        sourceMaterial.shape is RoundedRectangleBorder;
    const pillRadius = BorderRadius.all(Radius.circular(26));
    final startBorderRadius = isHomeSource
        ? (sourceMaterial.shape! as RoundedRectangleBorder).borderRadius
              .resolve(Directionality.of(flightContext))
        : pillRadius;
    final startColor = isHomeSource
        ? (sourceMaterial.color ?? colors.surfaceContainerLowest)
        : colors.surface;
    final hasQuery = searchController.text.isNotEmpty;
    final label = hasQuery ? searchController.text : 'Search destination';
    final textColor = hasQuery ? colors.onSurface : colors.onSurfaceVariant;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final progress = animation.value.clamp(0.0, 1.0);
        final borderRadius =
            BorderRadius.lerp(startBorderRadius, pillRadius, progress) ??
            pillRadius;
        final fillColor =
            Color.lerp(startColor, colors.surface, progress) ?? colors.surface;
        final horizontalPadding = isHomeSource
            ? lerpDouble(AppSpacing.lg, 12, progress)!
            : 12.0;
        final iconExtent = isHomeSource
            ? lerpDouble(19, AppSize.minimumTouchTarget, progress)!
            : AppSize.minimumTouchTarget;
        final iconSize = isHomeSource ? lerpDouble(19, 20, progress)! : 20.0;
        final iconGap = isHomeSource
            ? lerpDouble(AppSpacing.md, 8, progress)!
            : 8.0;
        final trailingArrowOpacity = isHomeSource
            ? (1.0 - progress * 2.0).clamp(0.0, 1.0)
            : 0.0;

        return Material(
          color: fillColor,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: BorderSide(color: colors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Row(
              children: [
                SizedBox(
                  width: iconExtent,
                  child: Center(
                    child: Icon(
                      LucideIcons.search,
                      color: colors.onSurface,
                      size: iconSize,
                    ),
                  ),
                ),
                SizedBox(width: iconGap),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: bodyLarge?.copyWith(
                      fontSize: 15,
                      color: textColor,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                if (trailingArrowOpacity > 0) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Opacity(
                    opacity: trailingArrowOpacity,
                    child: Icon(
                      LucideIcons.arrow_right,
                      color: colors.onSurfaceVariant,
                      size: 16,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
