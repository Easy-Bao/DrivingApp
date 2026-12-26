import 'package:design_system/design_system.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/formatters/search_destination_formatters.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const SearchDestinationResults({
  super.key,
  required this.places,
  required this.hasQuery,
  required this.isLoading,
  required this.isLoadingMoreNearby,
  required this.bottomPadding,
  required this.scrollController,
  required this.drivingDistances,
  required this.drivingDistanceRequests,
  required this.onPlaceSelected,
  this.errorMessage,
  this.onRetry,
}) extends StatelessWidget {
  final List<Place> places;
  final bool hasQuery;
  final bool isLoading;
  final bool isLoadingMoreNearby;
  final double bottomPadding;
  final ScrollController scrollController;
  final Map<String, double> drivingDistances;
  final Set<String> drivingDistanceRequests;
  final ValueChanged<Place> onPlaceSelected;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoading) return _buildLoadingList(context);
    if (places.isEmpty) {
      final shiftUp = hasQuery || MediaQuery.viewInsetsOf(context).bottom > 0;
      final emptyAlignment = shiftUp ? Alignment.topCenter : Alignment.center;
      final emptyPadding = EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        shiftUp ? AppSize.emptyStateKeyboardTopPadding : AppSpacing.xxl,
        AppSpacing.xxl,
        AppSpacing.xxl,
      );
      if (errorMessage case final message?) {
        return AppRetryErrorView(
          title: hasQuery ? 'Search unavailable' : 'Nearby places unavailable',
          message: message,
          onRetry: onRetry ?? () {},
          alignment: emptyAlignment,
          padding: emptyPadding,
        );
      }
      return AppEmptyView(
        illustration: AppIllustration.search,
        title: hasQuery ? 'No places found' : 'No nearby places found',
        message: hasQuery
            ? 'Check the spelling or try another name.'
            : 'Search for a place by name.',
        alignment: emptyAlignment,
        padding: emptyPadding,
      );
    }

    return ListView.separated(
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPadding + 16),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      itemCount: places.length + (!hasQuery && isLoadingMoreNearby ? 1 : 0),
      separatorBuilder: (_, _) =>
          Divider(height: 1, color: context.colorScheme.outlineVariant),
      itemBuilder: (context, index) {
        if (index == places.length) return _buildLoadingMoreRow(context);

        final place = places[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 4,
          ),
          leading: ExcludeSemantics(
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: context.colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: AppIcon(
                  _determinePlaceIcon(place.name),
                  color: context.colorScheme.onSurface,
                  size: 20,
                ),
              ),
            ),
          ),
          title: Text(
            place.name,
            style: context.textStyles.titleSmall?.copyWith(
              fontWeight: AppFontWeight.regular,
              fontSize: 15,
              color: context.colorScheme.onSurface,
            ),
          ),
          subtitle: Text(
            formatDestinationPlaceDistance(
              place,
              drivingDistances,
              drivingDistanceRequests,
            ),
            style: context.textStyles.bodySmall?.tabular.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          trailing: ExcludeSemantics(
            child: AppIcon(
              AppIcons.pin,
              size: 18,
              color: context.colorScheme.onSurface,
            ),
          ),
          onTap: () => onPlaceSelected(place),
        );
      },
    );
  }

  Widget _buildLoadingList(BuildContext context) {
    final hasPreviousResults = places.isNotEmpty;
    final bottomPaddingForLoading = hasPreviousResults
        ? bottomPadding
        : MediaQuery.paddingOf(context).bottom;

    return Skeletonizer.zone(
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPaddingForLoading + 16),
        physics: hasPreviousResults
            ? const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              )
            : null,
        itemCount: 8,
        separatorBuilder: (_, _) =>
            Divider(height: 1, color: context.colorScheme.outlineVariant),
        itemBuilder: (_, _) => const ListTile(
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          leading: Bone.circle(size: 44),
          title: Bone.text(width: 130, fontSize: 15),
          subtitle: Bone.text(width: 90, fontSize: 13),
          trailing: Bone.icon(size: 18),
        ),
      ),
    );
  }

  Widget _buildLoadingMoreRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.colorScheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Loading more nearby places...',
              style: context.textStyles.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
                fontWeight: AppFontWeight.regular,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _determinePlaceIcon(String name) {
    final lower = name.toLowerCase();

    if (lower.contains('school') ||
        lower.contains('university') ||
        lower.contains('college') ||
        lower.contains('high')) {
      return AppIcons.graduationCap;
    }

    if (lower.contains('hospital') ||
        lower.contains('clinic') ||
        lower.contains('doctor')) {
      return AppIcons.hospital;
    }

    if (lower.contains('resort') ||
        lower.contains('hotel') ||
        lower.contains('casa') ||
        lower.contains('hostel')) {
      return AppIcons.building;
    }

    if (lower.contains('bank') ||
        lower.contains('bpi') ||
        lower.contains('bdo')) {
      return AppIcons.landmark;
    }

    if (lower.contains('cafe') ||
        lower.contains('coffee') ||
        lower.contains('tea')) {
      return AppIcons.coffee;
    }

    if (lower.contains('store') ||
        lower.contains('robinsons') ||
        lower.contains('mall')) {
      return AppIcons.store;
    }

    return AppIcons.pin;
  }
}
