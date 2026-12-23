import 'dart:async';

import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/booking.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_avatar_button.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_photo.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_profile_details_sheet.dart';
import 'package:skeletonizer/skeletonizer.dart';

class DriverDropdownCard extends StatefulWidget {
  final Driver driver;
  final bool isNearestDriver;
  final bool isProfileVisible;
  final VoidCallback onViewFullProfilePressed;
  final VoidCallback onProfileBackPressed;
  final VoidCallback onSelectDriverPressed;
  final VoidCallback onCloseDropdownPressed;
  final DriverProfileRepository profileRepository;
  final BookingBloc? bookingBloc;

  const DriverDropdownCard({
    super.key,
    required this.driver,
    required this.isNearestDriver,
    this.isProfileVisible = false,
    required this.onViewFullProfilePressed,
    required this.onProfileBackPressed,
    required this.onSelectDriverPressed,
    required this.onCloseDropdownPressed,
    required this.profileRepository,
    this.bookingBloc,
  });

  @override
  State<DriverDropdownCard> createState() => _DriverDropdownCardState();
}

class _DriverDropdownCardState()
    extends State<DriverDropdownCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dropdownAnimationController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  bool _hasStartedEntrance = false;

  @override
  void initState() {
    super.initState();
    _dropdownAnimationController = AnimationController(
      vsync: this,
      duration: AppTransitions.pushDuration,
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, -0.18), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _dropdownAnimationController,
            curve: AppMotion.easeOut,
          ),
        );

    _fadeAnimation = CurvedAnimation(
      parent: _dropdownAnimationController,
      curve: AppMotion.easeOut,
    );

    _requestDriverReviews();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStartedEntrance) return;
    _hasStartedEntrance = true;
    if (AppMotion.reduceMotion(context)) {
      _dropdownAnimationController.value = 1;
    } else {
      unawaited(_dropdownAnimationController.forward());
    }
  }

  @override
  void didUpdateWidget(covariant DriverDropdownCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.driver.id != widget.driver.id) _requestDriverReviews();
  }

  BookingBloc? get _bookingBloc {
    if (widget.bookingBloc != null) return widget.bookingBloc;
    try {
      return context.read<BookingBloc>();
    } catch (_) {
      return null;
    }
  }

  void _requestDriverReviews() {
    _bookingBloc?.add(LoadDriverReviewsEvent(driverId: widget.driver.id));
  }

  ({List<DriverReview> reviews, bool isLoading}) _feedbackForState(
    BookingState state,
  ) {
    if (state is! NearestDriverFound ||
        state.reviewsDriverId != widget.driver.id) {
      return (reviews: const [], isLoading: true);
    }

    final visibleReviews = state.reviews
        .where((review) => review.comment.isNotEmpty)
        .take(6)
        .toList(growable: false);
    if (state.isLoadingReviews || visibleReviews.isNotEmpty) {
      return (reviews: visibleReviews, isLoading: state.isLoadingReviews);
    }

    final fallbackFeedback = widget.driver.recentFeedback?.trim();
    if (fallbackFeedback == null || fallbackFeedback.isEmpty) {
      return (reviews: const [], isLoading: false);
    }
    return (
      reviews: [
        DriverReview(
          passengerName: 'Passenger',
          comment: fallbackFeedback,
          rating: widget.driver.rating,
        ),
      ],
      isLoading: false,
    );
  }

  Widget _buildReviewCountLabel() {
    final bloc = _bookingBloc;
    final labelStyle = context.textStyles.labelSmall?.tabular.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    );
    if (bloc == null) {
      return Text('Reviews', style: labelStyle);
    }
    return BlocBuilder<BookingBloc, BookingState>(
      bloc: bloc,
      builder: (context, state) {
        final feedback = _feedbackForState(state);
        final label = feedback.isLoading
            ? 'Reviews'
            : feedback.reviews.isEmpty
            ? '0 reviews'
            : feedback.reviews.length == 6
            ? '6+ reviews'
            : '${feedback.reviews.length} reviews';
        return Text(label, style: labelStyle);
      },
    );
  }

  Widget _buildRecentFeedbackList() {
    final bloc = _bookingBloc;
    final emptyStyle = context.textStyles.bodySmall?.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    );
    if (bloc == null) {
      return Text('No feedback yet.', style: emptyStyle);
    }
    return BlocBuilder<BookingBloc, BookingState>(
      bloc: bloc,
      builder: (context, state) {
        final feedback = _feedbackForState(state);
        return SizedBox(
          width: double.infinity,
          height: feedback.isLoading || feedback.reviews.isEmpty ? null : 190,
          child: feedback.isLoading
              ? const Skeletonizer.zone(
                  key: ValueKey('driver-feedback-loading-skeleton'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Bone.multiText(lines: 2, fontSize: 12),
                      SizedBox(height: 8),
                      Bone.multiText(lines: 2, fontSize: 12),
                    ],
                  ),
                )
              : feedback.reviews.isEmpty
              ? Text('No feedback yet.', style: emptyStyle)
              : ListView.separated(
                  primary: false,
                  padding: EdgeInsets.zero,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: feedback.reviews.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: context.colorScheme.outlineVariant.withValues(
                      alpha: 0.7,
                    ),
                  ),
                  itemBuilder: (_, index) =>
                      _buildReviewRow(feedback.reviews[index]),
                ),
        );
      },
    );
  }

  Widget _buildReviewRow(DriverReview review) {
    final colors = context.colorScheme;
    final passengerName = review.passengerName.trim();
    final comment = review.comment;
    final date = review.displayDate;
    final rating = review.rating;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  passengerName.isEmpty ? 'Passenger' : passengerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.labelMedium?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              if (date.isNotEmpty)
                Text(
                  date,
                  style: context.textStyles.labelSmall?.tabular.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Semantics(
            label: '${rating.toStringAsFixed(1)} out of 5 stars',
            excludeSemantics: true,
            child: Row(
              children: [
                ...List.generate(5, (index) {
                  final filled = rating >= index + 1;
                  return AppIcon(
                    filled ? AppIcons.starFilled : AppIcons.star,
                    size: 12,
                    color: filled
                        ? context.semanticColors.rating
                        : colors.outlineVariant,
                  );
                }),
                const SizedBox(width: 4),
                Text(
                  rating.toStringAsFixed(1),
                  style: context.textStyles.labelSmall?.tabular.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '“$comment”',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.bodySmall?.copyWith(
              height: 1.35,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _dropdownAnimationController.dispose();
    super.dispose();
  }

  String get _vehicleSummary => [
    widget.driver.vehicleType.trim(),
    widget.driver.plateNumber.trim(),
  ].where((value) => value.isNotEmpty).join(' · ');

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final availableWidth = MediaQuery.sizeOf(context).width;
    final isCompactScreen = availableWidth <= 600.0;

    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440.0),
            child: Container(
              margin: EdgeInsets.symmetric(
                horizontal: isCompactScreen ? 12.0 : 20.0,
                vertical: 8.0,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.sheet),
                boxShadow: AppShadow.floating,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AnimatedSize(
                  duration: AppMotion.resolveDuration(context, AppMotion.fast),
                  curve: AppMotion.easeOut,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: AppMotion.resolveDuration(
                      context,
                      AppMotion.fast,
                    ),
                    switchInCurve: AppMotion.easeOut,
                    switchOutCurve: AppMotion.easeOutReverse,
                    layoutBuilder: (currentChild, _) => ClipRect(
                      child: currentChild ?? const SizedBox.shrink(),
                    ),
                    transitionBuilder: (child, animation) {
                      final reduceMotion = AppMotion.reduceMotion(context);
                      final isProfile =
                          child.key ==
                          ValueKey('driver-profile-${widget.driver.id}');
                      final beginOffset = reduceMotion
                          ? Offset.zero
                          : Offset(isProfile ? 0.08 : -0.08, 0);
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: beginOffset,
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: widget.isProfileVisible
                        ? DriverProfileDetailsSheet(
                            key: ValueKey('driver-profile-${widget.driver.id}'),
                            driverId: widget.driver.id,
                            driverName: widget.driver.displayName,
                            vehicleType: widget.driver.vehicleType,
                            plateNumber: widget.driver.plateNumber,
                            rating: widget.driver.rating.toStringAsFixed(1),
                            onboardPassengerCount:
                                widget.driver.onboardPassengerCount,
                            embedded: true,
                            onBackPressed: widget.onProfileBackPressed,
                            repository: widget.profileRepository,
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  DriverAvatarButton(
                                    driverName: widget.driver.displayName,
                                    onPressed: widget.onViewFullProfilePressed,
                                    child: DriverPhoto(
                                      driverId: widget.driver.id,
                                      size: 48,
                                      fallback: Container(
                                        width: 48.0,
                                        height: 48.0,
                                        decoration: BoxDecoration(
                                          color: colors.surfaceContainerHighest,
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: AppIcon(
                                          AppIcons.account,
                                          color: colors.onSurface,
                                          size: 24.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                widget.driver.displayName,
                                                style: context
                                                    .textStyles
                                                    .titleMedium
                                                    ?.copyWith(
                                                      color: colors.onSurface,
                                                    ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (widget.isNearestDriver) ...[
                                              const SizedBox(width: 6.0),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8.0,
                                                      vertical: 2.0,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: colors.primary,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppRadius.sm,
                                                      ),
                                                ),
                                                child: Text(
                                                  'Top match',
                                                  style: context
                                                      .textStyles
                                                      .labelSmall
                                                      ?.copyWith(
                                                        color: colors.onPrimary,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _vehicleSummary,
                                          style: context
                                              .textStyles
                                              .bodyMedium
                                              ?.tabular
                                              .copyWith(
                                                color: colors.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: widget.onCloseDropdownPressed,
                                    tooltip: 'Close',
                                    style: AppQuietInteraction.iconButtonStyle(
                                      colors,
                                      foregroundColor: colors.onSurfaceVariant,
                                    ),
                                    icon: const AppIcon(
                                      AppIcons.close,
                                      size: 19.0,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: [
                                  _AvailabilityLabel(
                                    isOnTrip: widget.driver.hasPassengerOnboard,
                                  ),
                                  const Spacer(),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AppIcon(
                                        AppIcons.starFilled,
                                        color: context.semanticColors.rating,
                                        size: 16.0,
                                      ),
                                      const SizedBox(width: 4.0),
                                      Text(
                                        widget.driver.rating.toStringAsFixed(1),
                                        style: context
                                            .textStyles
                                            .labelSmall
                                            ?.tabular
                                            .copyWith(color: colors.onSurface),
                                      ),
                                      const SizedBox(width: 5.0),
                                      _buildReviewCountLabel(),
                                    ],
                                  ),
                                ],
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                ),
                                child: Divider(height: 1),
                              ),
                              Text(
                                'Recent feedback',
                                style: context.textStyles.titleSmall?.copyWith(
                                  color: colors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _buildRecentFeedbackList(),
                              const SizedBox(height: AppSpacing.md),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: widget.onViewFullProfilePressed,
                                  style:
                                      AppQuietInteraction.outlinedButtonStyle(
                                        context,
                                      ).copyWith(
                                        minimumSize:
                                            const WidgetStatePropertyAll(
                                              Size.fromHeight(
                                                AppSize.minimumTouchTarget,
                                              ),
                                            ),
                                      ),
                                  child: const Text('View full profile'),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: widget.onSelectDriverPressed,
                                  style:
                                      AppQuietInteraction.filledButtonStyle(
                                        context,
                                      ).copyWith(
                                        minimumSize:
                                            const WidgetStatePropertyAll(
                                              Size.fromHeight(
                                                AppSize.minimumTouchTarget,
                                              ),
                                            ),
                                      ),
                                  child: const Text('Book this driver'),
                                ),
                              ),
                            ],
                          ),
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

class const _AvailabilityLabel({required this.isOnTrip})
    extends StatelessWidget {
  final bool isOnTrip;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final (background, foreground, icon, label) = isOnTrip
        ? (
            semantic.warningContainer,
            semantic.onWarningContainer,
            AppIcons.users,
            'On a trip',
          )
        : (
            semantic.successContainer,
            semantic.onSuccessContainer,
            AppIcons.accountCheck,
            'Available',
          );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 14, color: foreground),
          const SizedBox(width: 6),
          Text(
            label,
            style: context.textStyles.labelMedium?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
