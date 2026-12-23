import 'dart:async';

import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/driver_profile/domain/entities/driver_profile_stats.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_photo.dart';
import 'package:skeletonizer/skeletonizer.dart';

Future<void> showDriverProfileSheet(
  BuildContext context, {
  required String driverId,
  required String driverName,
  required String vehicleType,
  required String plateNumber,
  required String rating,
  int? onboardPassengerCount,
  required DriverProfileRepository repository,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  elevation: 0,
  sheetAnimationStyle: AnimationStyle(
    duration: AppMotion.resolveDuration(context, AppMotion.sheet),
    reverseDuration: AppMotion.resolveDuration(context, AppMotion.routeReverse),
    curve: AppMotion.drawer,
    reverseCurve: AppMotion.drawerReverse,
  ),
  builder: (_) => DriverProfileDetailsSheet(
    driverId: driverId,
    driverName: driverName,
    vehicleType: vehicleType,
    plateNumber: plateNumber,
    rating: rating,
    onboardPassengerCount: onboardPassengerCount,
    repository: repository,
  ),
);

class DriverProfileDetailsSheet extends StatefulWidget {
  const DriverProfileDetailsSheet({
    super.key,
    required this.driverId,
    required this.driverName,
    required this.vehicleType,
    required this.plateNumber,
    required this.rating,
    this.onboardPassengerCount,
    this.embedded = false,
    this.onBackPressed,
    required this.repository,
  });
  final String driverId;
  final String driverName;
  final String vehicleType;
  final String plateNumber;
  final String rating;
  final int? onboardPassengerCount;
  final bool embedded;
  final VoidCallback? onBackPressed;
  final DriverProfileRepository repository;

  @override
  State<DriverProfileDetailsSheet> createState() =>
      _DriverProfileDetailsSheetState();
}

class _DriverProfileDetailsSheetState extends State<DriverProfileDetailsSheet> {
  static const _reviewPageSize = 15;
  late final ScrollController _scrollController;
  bool _isLoadingStats = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 1;
  String? _nextCursor;
  DriverProfileStats? _stats;
  String? _reviewsErrorMessage;
  String? _loadMoreErrorMessage;
  List<DriverReview> _driverReviewsList = <DriverReview>[];

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    unawaited(_loadDriverProfileStats());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients ||
        _loadMoreErrorMessage != null ||
        _reviewsErrorMessage != null) {
      return;
    }
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      unawaited(_loadMoreDriverReviews());
    }
  }

  Future<void> _loadDriverProfileStats() async {
    _currentPage = 1;
    _nextCursor = null;
    _hasMore = true;
    if (mounted && !_isLoadingStats) {
      setState(() {
        _isLoadingStats = true;
        _reviewsErrorMessage = null;
        _loadMoreErrorMessage = null;
      });
    }
    final statsFuture = widget.repository.fetchStatsResult(widget.driverId);
    final reviewsFuture = widget.repository.fetchReviewsResult(
      widget.driverId,
      page: _currentPage,
      limit: _reviewPageSize,
    );
    DriverProfileStats? stats;
    var reviews = <DriverReview>[];
    String? reviewsErrorMessage;
    (await statsFuture).fold((_) {}, (value) => stats = value);
    (await reviewsFuture).fold(
      (failure) {
        _hasMore = false;
        reviewsErrorMessage = failure.message;
      },
      (value) {
        reviews = List<DriverReview>.of(value.items);
        _hasMore = value.hasMore;
        _nextCursor = value.nextCursor;
      },
    );

    if (mounted) {
      setState(() {
        _stats = stats;
        _driverReviewsList = reviews;
        _reviewsErrorMessage = reviewsErrorMessage;
        _loadMoreErrorMessage = null;
        _isLoadingStats = false;
      });
      _fillViewportAfterLayout();
    }
  }

  void _fillViewportAfterLayout() {
    if (!_hasMore) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onScroll();
    });
  }

  Future<void> _loadMoreDriverReviews() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() {
      _isLoadingMore = true;
      _loadMoreErrorMessage = null;
    });

    final nextPage = _currentPage + 1;
    var nextReviews = const <DriverReview>[];
    String? loadMoreError;
    (await widget.repository.fetchReviewsResult(
      widget.driverId,
      page: nextPage,
      cursor: _nextCursor,
      limit: _reviewPageSize,
    )).fold((failure) => loadMoreError = failure.message, (value) {
      nextReviews = value.items;
      _hasMore = value.hasMore;
      _nextCursor = value.nextCursor;
    });

    if (mounted) {
      setState(() {
        if (loadMoreError == null) {
          _currentPage = nextPage;
          _driverReviewsList = <DriverReview>[
            ..._driverReviewsList,
            ...nextReviews,
          ];
        }
        _loadMoreErrorMessage = loadMoreError;
        _isLoadingMore = false;
      });
      if (loadMoreError == null) _fillViewportAfterLayout();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 470),
        child: _buildProfileContent(),
      );
    }

    final sheetHeight = MediaQuery.sizeOf(context).height * 0.74;
    return AppBottomSheetContainer(
      showShadow: true,
      maxWidth: 550.0,
      padding: const EdgeInsets.fromLTRB(
        AppLayout.pagePadding,
        AppSpacing.sm + 2,
        AppLayout.pagePadding,
        AppLayout.pagePadding,
      ),
      child: SizedBox(height: sheetHeight, child: _buildProfileContent()),
    );
  }

  Widget _buildProfileContent() {
    final colors = context.colorScheme;
    final hairline = colors.outlineVariant.withValues(alpha: 0.7);
    final vehicleSummary = [
      widget.vehicleType.trim(),
      widget.plateNumber.trim(),
    ].where((value) => value.isNotEmpty).join(' · ');
    final stats = _stats;
    final standing = [
      if (stats != null && stats.isVerified) 'Verified driver',
      if (stats?.drivingSince case final since?) 'Since ${since.year}',
    ].join(' · ');
    final rating = stats != null && stats.ratingCount > 0
        ? stats.averageRating.toStringAsFixed(1)
        : widget.rating.trim();
    final onboardPassengerCount = widget.onboardPassengerCount;
    final pending = _isLoadingStats ? '…' : '—';
    final metrics = [
      (rating.isEmpty ? '—' : rating, 'Rating'),
      (stats?.ratingCount.toString() ?? pending, 'Reviews'),
      (stats?.completedTrips.toString() ?? pending, 'Rides done'),
      if (onboardPassengerCount != null)
        ('$onboardPassengerCount/5', 'Onboard'),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.embedded)
          Row(
            children: [
              IconButton(
                key: const ValueKey('driver-profile-back'),
                onPressed: widget.onBackPressed,
                style: AppQuietInteraction.iconButtonStyle(
                  colors,
                  foregroundColor: colors.onSurface,
                ),
                icon: const AppIcon(AppIcons.arrowLeft, size: 19),
                tooltip: 'Back',
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Driver profile',
                style: context.textStyles.titleMedium?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            ExcludeSemantics(
              child: DriverPhoto(
                driverId: widget.driverId,
                size: 64,
                fallback: CircleAvatar(
                  radius: 32,
                  backgroundColor: colors.surfaceContainerHigh,
                  foregroundColor: colors.onSurfaceVariant,
                  child: const AppIcon(AppIcons.account, size: 26),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      widget.driverName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.titleLarge?.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  if (vehicleSummary.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      vehicleSummary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.bodySmall?.tabular.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (standing.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      standing,
                      style: context.textStyles.bodySmall?.tabular.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Divider(height: 1, color: hairline),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final (index, (value, label)) in metrics.indexed) ...[
              if (index > 0) Container(width: 1, height: 36, color: hairline),
              Flexible(
                child: _buildMetric(value: value, label: label),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Divider(height: 1, color: hairline),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          header: true,
          child: Text(
            'Reviews',
            style: context.textStyles.titleSmall?.copyWith(
              color: colors.onSurface,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(child: _buildReviews()),
      ],
    );
  }

  Widget _buildReviews() {
    final colors = context.colorScheme;
    final hairline = colors.outlineVariant.withValues(alpha: 0.7);
    if (_isLoadingStats) {
      return Skeletonizer.zone(
        key: const ValueKey<String>('driver-profile-reviews-loading-skeleton'),
        child: ListView.separated(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: 3,
          separatorBuilder: (_, _) => Divider(height: 1, color: hairline),
          itemBuilder: (_, _) => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Bone.text(width: 110, fontSize: 14)),
                    Bone.text(width: 42, fontSize: 11),
                  ],
                ),
                SizedBox(height: 6),
                Bone.text(width: 96, fontSize: 12),
                SizedBox(height: 6),
                Bone.multiText(lines: 2, fontSize: 12),
              ],
            ),
          ),
        ),
      );
    }
    if (_driverReviewsList.isEmpty) {
      if (_reviewsErrorMessage case final errorMessage?) {
        return AppRetryErrorView(
          title: 'Unable to load reviews',
          message: errorMessage,
          onRetry: () => unawaited(_loadDriverProfileStats()),
        );
      }
      return Center(
        key: const ValueKey<String>('driver-profile-reviews-empty'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: AppIcon(
                  AppIcons.messageSquare,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'No reviews yet.',
              style: context.textStyles.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    final showsFooter =
        _hasMore || _isLoadingMore || _loadMoreErrorMessage != null;
    return ListView.separated(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: _driverReviewsList.length + (showsFooter ? 1 : 0),
      separatorBuilder: (_, _) => Divider(height: 1, color: hairline),
      itemBuilder: (context, index) {
        if (index == _driverReviewsList.length) {
          if (_loadMoreErrorMessage case final loadMoreError?) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      loadMoreError,
                      style: context.textStyles.bodySmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => unawaited(_loadMoreDriverReviews()),
                    style: AppQuietInteraction.textButtonStyle(
                      colors,
                      foregroundColor: colors.onSurface,
                    ),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: colors.onSurface,
                  strokeWidth: 2,
                ),
              ),
            ),
          );
        }
        final review = _driverReviewsList[index];
        return AppReviewTile(
          authorName: review.passengerName,
          rating: review.rating,
          comment: review.comment,
          dateLabel: review.displayDate,
        );
      },
    );
  }

  Widget _buildMetric({required String value, required String label}) {
    final colors = context.colorScheme;
    return Column(
      children: [
        Text(
          value,
          style: context.textStyles.titleMedium?.tabular.copyWith(
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: context.textStyles.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
