import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/booking/presentation/widgets/search_bar_hero_surface.dart';
import 'package:passenger/src/features/home/presentation/bloc/home/home_cubit.dart';
import 'package:passenger/src/features/home/presentation/bloc/home/home_state.dart';
import 'package:passenger/src/features/home/presentation/widgets/destination_search_hint.dart';
import 'package:passenger/src/features/home/presentation/widgets/recent_ride_history_empty_state.dart';
import 'package:passenger/src/features/home/presentation/widgets/recent_ride_history_preview.dart';
import 'package:passenger/src/features/home/presentation/widgets/saved_place_quick_actions.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_history/ride_history_bloc.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';
import 'package:passenger/src/features/saved_places/presentation/bloc/saved_places_cubit.dart';
import 'package:passenger/src/features/saved_places/presentation/bloc/saved_places_state.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const HomePickupStatus({super.key, required this.onRetry})
    extends StatelessWidget {
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;
    return BlocBuilder<HomeCubit, HomeState>(
      buildWhen: (previous, current) =>
          previous.currentAddress != current.currentAddress ||
          previous.locationErrorMessage != current.locationErrorMessage ||
          previous.isLoading != current.isLoading,
      builder: (context, state) {
        final error = state.locationErrorMessage.trim();
        final address = state.currentAddress.trim();
        if (error.isNotEmpty && address.isEmpty) {
          return Semantics(
            liveRegion: true,
            child: Row(
              key: const ValueKey<String>('home-pickup-error'),
              children: [
                Expanded(
                  child: Text(
                    error,
                    style: textStyles.bodyMedium?.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onRetry,
                  style: AppQuietInteraction.textButtonStyle(colors),
                  child: const Text('Try again'),
                ),
              ],
            ),
          );
        }
        final label = address.isNotEmpty
            ? 'Pickup: $address'
            : state.isLoading
            ? 'Finding your location'
            : '';
        if (label.isEmpty) return const SizedBox.shrink();
        return Row(
          children: [
            ExcludeSemantics(
              child: AppIcon(AppIcons.pin, size: 18, color: colors.onSurface),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                label,
                key: const ValueKey<String>('home-pickup-address'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyles.bodyMedium?.copyWith(color: colors.onSurface),
              ),
            ),
          ],
        );
      },
    );
  }
}

class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final radius = BorderRadius.circular(AppRadius.lg);
    return BlocBuilder<HomeCubit, HomeState>(
      buildWhen: (previous, current) =>
          previous.nearbyPlaceNames != current.nearbyPlaceNames ||
          previous.recentLocations != current.recentLocations,
      builder: (context, state) {
        final suggestions = state.nearbyPlaceNames.isNotEmpty
            ? state.nearbyPlaceNames
            : state.recentLocations.isEmpty
            ? const <String>[]
            : [for (final location in state.recentLocations) location.title];
        return Semantics(
          button: true,
          label: 'Search for a destination',
          hint: 'Opens destination search',
          onTap: onTap,
          excludeSemantics: true,
          child: HeroMode(
            enabled: !AppMotion.reduceMotion(context),
            child: Hero(
              tag: BookingRoutes.searchBarHeroTag,
              createRectTween: (begin, end) =>
                  RectTween(begin: begin, end: end),
              child: SearchBarHeroSurface(
                color: colors.surfaceContainerLowest,
                borderRadius: radius,
                borderColor: Colors.transparent,
                child: InkWell(
                  borderRadius: radius,
                  enableFeedback: false,
                  splashFactory: NoSplash.splashFactory,
                  overlayColor: AppQuietInteraction.focusOverlay(
                    colors.primary,
                    alpha: 0.08,
                  ),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.sm,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        ExcludeSemantics(
                          child: AppIcon(
                            AppIcons.search,
                            color: colors.onSurface,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: HomeDestinationSearchHint(
                            suggestions: suggestions,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        ExcludeSemantics(
                          child: AppIconTile(
                            AppIcons.arrowRight,
                            size: 40,
                            color: colors.onPrimary,
                            backgroundColor: colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class HomeSavedPlacesSection extends StatelessWidget {
  const HomeSavedPlacesSection({
    super.key,
    required this.horizontalPadding,
    required this.isAuthenticated,
    required this.onPlaceTap,
    required this.onPlaceLongPress,
    required this.onAddPlace,
  });

  final double horizontalPadding;
  final bool isAuthenticated;
  final ValueChanged<SavedPlace> onPlaceTap;
  final void Function(int index, SavedPlace place) onPlaceLongPress;
  final VoidCallback onAddPlace;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SavedPlacesCubit, SavedPlacesState>(
      buildWhen: (previous, current) =>
          previous.isLoading != current.isLoading ||
          previous.places != current.places,
      builder: (context, state) {
        if (isAuthenticated && state.isLoading && state.places.isNotEmpty) {
          final placeholderCount = state.places.length + 1;
          return Skeletonizer.zone(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  for (var index = 0; index < placeholderCount; index++)
                    const Padding(
                      padding: EdgeInsets.only(right: AppSpacing.sm),
                      child: Bone.button(
                        width: 90,
                        height: AppSize.minimumTouchTarget,
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadius.md),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }

        return SavedPlaceQuickActions(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          places: isAuthenticated ? state.places : const [],
          onPlaceTap: onPlaceTap,
          onPlaceLongPress: (place) {
            final index = state.places.indexOf(place);
            if (index >= 0) {
              onPlaceLongPress(index, place);
            }
          },
          onAddPlace: onAddPlace,
        );
      },
    );
  }
}

class HomeRecentActivitySection extends StatelessWidget {
  const HomeRecentActivitySection({
    super.key,
    required this.isAuthenticated,
    required this.onRideTap,
    required this.onRetry,
    this.previewLimit = 5,
  });

  final bool isAuthenticated;
  final ValueChanged<RideHistory> onRideTap;
  final VoidCallback onRetry;
  final int previewLimit;

  @override
  Widget build(BuildContext context) {
    if (!isAuthenticated) {
      return const RecentRideHistoryEmptyState(isGuest: true);
    }

    return BlocBuilder<RideHistoryBloc, RideHistoryState>(
      builder: (context, state) {
        if (state is RideHistoryLoading) {
          final itemCount = state.hasExistingRides
              ? state.existingRideCount.clamp(1, previewLimit).toInt()
              : 3;
          return Skeletonizer.zone(
            child: ListView.separated(
              padding: const EdgeInsets.only(
                bottom: AppFloatingTabBar.height + AppSpacing.xxxl,
              ),
              physics: const BouncingScrollPhysics(),
              itemCount: itemCount,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                indent: 60,
                color: context.colorScheme.outlineVariant.withValues(
                  alpha: 0.7,
                ),
              ),
              itemBuilder: (_, _) => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Bone.square(
                      size: 44,
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.md),
                      ),
                    ),
                    SizedBox(width: AppSpacing.lg),
                    Expanded(child: Bone.multiText(lines: 2, fontSize: 13)),
                  ],
                ),
              ),
            ),
          );
        }
        if (state is RideHistoryError) {
          return _buildError(context, state);
        }
        if (state is! RideHistoryLoaded) {
          return const RecentRideHistoryEmptyState(isGuest: false);
        }
        final recentRides = _deduplicateRecentRides(state.past);
        if (recentRides.isEmpty) {
          return const RecentRideHistoryEmptyState(isGuest: false);
        }
        return RecentRideHistoryPreview(
          rides: recentRides,
          onRideTap: onRideTap,
        );
      },
    );
  }

  List<RideHistory> _deduplicateRecentRides(List<RideHistory> past) {
    final seenDestinations = <String>{};
    final recentRides = <RideHistory>[];
    for (final ride in past) {
      final destinationKey = ride.destination.trim().toLowerCase();
      if (destinationKey.isEmpty || seenDestinations.add(destinationKey)) {
        recentRides.add(ride);
      }
      if (recentRides.length >= previewLimit) {
        break;
      }
    }
    return recentRides;
  }

  Widget _buildError(BuildContext context, RideHistoryError state) {
    if (AppNetworkStatusScope.isUnavailableOf(context)) {
      return const SizedBox.shrink();
    }
    final title = switch (state.failureKind) {
      RideHistoryFailureKind.connection => 'No internet connection',
      RideHistoryFailureKind.server ||
      RideHistoryFailureKind.other => 'Unable to load activity',
    };
    return AppEmptyView(
      illustration: AppIllustration.offline,
      title: title,
      message: state.message,
      actionLabel: 'Retry activity',
      onAction: onRetry,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.lg,
        AppSpacing.xxl,
        AppFloatingTabBar.height + AppSpacing.xxxl,
      ),
    );
  }
}
