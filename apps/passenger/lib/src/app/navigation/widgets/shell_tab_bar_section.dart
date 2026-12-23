import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/floating_tab_bar.dart';
import 'package:passenger/src/app/navigation/widgets/active_booking_banner.dart';
import 'package:passenger/src/app/navigation/widgets/active_ride_banner.dart';
import 'package:passenger/src/app/navigation/widgets/pending_booking_banner.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_cubit.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_state.dart';
import 'package:passenger/src/features/booking/domain/entities/booking_draft.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking_draft/booking_draft_cubit.dart';
import 'package:passenger/src/features/inbox/presentation/bloc/inbox_cubit.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';

class ShellTabBarSection extends StatelessWidget {
  const ShellTabBarSection({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.inboxCubit,
    this.profileCubit,
    required this.pagePosition,
    required this.trackCubit,
    required this.bookingBloc,
    required this.bookingDraftCubit,
    required this.dismissedBookingFailure,
    required this.onResumeRide,
    required this.onResumeMatchedRide,
    required this.onOpenFindingDriver,
    required this.onRetryDriverSearch,
    required this.onConfirmCancelDriverSearch,
    required this.onDismissBookingNotice,
    required this.onContinuePendingBooking,
    this.bannerOnly = false,
  });

  final bool bannerOnly;

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final InboxCubit inboxCubit;
  final ProfileCubit? profileCubit;
  final ValueListenable<double> pagePosition;
  final TrackDriverCubit? trackCubit;
  final BookingBloc? bookingBloc;
  final BookingDraftCubit? bookingDraftCubit;
  final BookingFailure? dismissedBookingFailure;
  final Future<void> Function() onResumeRide;
  final Future<void> Function(String? rideId) onResumeMatchedRide;
  final ValueChanged<ActiveDriverSearch> onOpenFindingDriver;
  final void Function(BookingBloc bookingBloc, ActiveDriverSearch search)
  onRetryDriverSearch;
  final Future<void> Function(BookingBloc bookingBloc, String destinationName)
  onConfirmCancelDriverSearch;
  final void Function(BookingBloc bookingBloc, BookingFailure failure)
  onDismissBookingNotice;
  final Future<void> Function(
    BookingDraft draft,
    BookingDraftCubit draftCubit, {
    required TrackDriverState? trackState,
    required BookingBloc? bookingBloc,
  })
  onContinuePendingBooking;

  @override
  Widget build(BuildContext context) {
    final track = trackCubit;
    if (track == null) return _buildWithBooking();
    return BlocBuilder<TrackDriverCubit, TrackDriverState>(
      bloc: track,
      buildWhen: _shouldRebuildForTrackState,
      builder: (_, trackState) => _buildWithBooking(trackState: trackState),
    );
  }

  Widget _buildWithBooking({TrackDriverState? trackState}) {
    final booking = bookingBloc;
    if (booking == null) return _buildWithDraft(trackState: trackState);
    return BlocBuilder<BookingBloc, BookingState>(
      bloc: booking,
      buildWhen: (previous, current) =>
          _shouldRebuildForBookingState(booking, previous, current),
      builder: (_, bookingState) =>
          _buildWithDraft(trackState: trackState, bookingState: bookingState),
    );
  }

  Widget _buildWithDraft({
    TrackDriverState? trackState,
    BookingState? bookingState,
  }) {
    final draftCubit = bookingDraftCubit;
    if (draftCubit == null) {
      return _buildFloatingTabBar(
        trackState: trackState,
        bookingState: bookingState,
      );
    }
    return BlocBuilder<BookingDraftCubit, BookingDraftState>(
      bloc: draftCubit,
      buildWhen: (previous, current) => previous.draft != current.draft,
      builder: (_, draftState) => _buildFloatingTabBar(
        trackState: trackState,
        bookingState: bookingState,
        draft: draftState.draft,
      ),
    );
  }

  Widget _buildFloatingTabBar({
    TrackDriverState? trackState,
    BookingState? bookingState,
    BookingDraft? draft,
  }) {
    final booking = bookingBloc;
    final draftCubit = bookingDraftCubit;
    final Widget? banner =
        (trackState != null ? _buildActiveRideBanner(trackState) : null) ??
        (booking != null && bookingState != null
            ? _buildActiveBookingBanner(booking, bookingState)
            : null) ??
        (draftCubit != null && draft != null
            ? _buildPendingBookingBanner(
                draft: draft,
                draftCubit: draftCubit,
                trackState: trackState,
                bookingBloc: booking,
              )
            : null);

    if (bannerOnly) {
      return Builder(
        builder: (context) => AnimatedSize(
          duration: AppMotion.resolveDuration(context, AppMotion.medium),
          curve: AppMotion.easeOut,
          alignment: Alignment.bottomCenter,
          child: banner == null
              ? const SizedBox.shrink()
              : _WideStatusBanner(child: banner),
        ),
      );
    }

    return FloatingTabBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      inboxCubit: inboxCubit,
      profileCubit: profileCubit,
      pagePosition: pagePosition,
      activeRideBanner: banner,
    );
  }

  Widget? _buildActiveRideBanner(TrackDriverState trackState) {
    if (trackState.isTerminal || !trackState.isTracking) return null;

    final statusText = trackState.isInTransit
        ? 'On your trip'
        : trackState.hasArrived
        ? 'Driver arrived'
        : 'Driver is on the way';

    return ActiveRideBanner(
      statusText: statusText,
      driverName: trackState.activeDriverName.isNotEmpty
          ? trackState.activeDriverName
          : 'Driver',
      vehicleType: trackState.activeVehicleType,
      vehicleInfo: [
        trackState.activeVehicleType,
        trackState.activeVehiclePlate,
      ].where((value) => value.trim().isNotEmpty).join(' · '),
      onResume: () => unawaited(onResumeRide()),
    );
  }

  Widget? _buildActiveBookingBanner(
    BookingBloc bookingBloc,
    BookingState state,
  ) {
    final activeSearch = bookingBloc.activeDriverSearch;
    switch (state) {
      case BookingInitial() || BookingCanceled():
        return null;
      case BookingDriverMatched(:final matchResult, :final rideId):
        return ActiveBookingBanner(
          title: 'Driver accepted',
          subtitle: '${matchResult.driverName} is on the way.',
          tone: ActiveBookingBannerTone.matched,
          icon: AppIcons.car,
          vehicleType: matchResult.vehicleType,
          announceLiveRegion: true,
          actionLabel: 'Resume trip',
          onAction: () => unawaited(onResumeMatchedRide(rideId)),
        );
      case BookingRideRecovered(:final rideId):
        return ActiveBookingBanner(
          title: 'Driver accepted',
          subtitle: 'Your driver is on the way.',
          tone: ActiveBookingBannerTone.matched,
          icon: AppIcons.car,
          announceLiveRegion: true,
          actionLabel: 'Resume trip',
          onAction: () => unawaited(onResumeMatchedRide(rideId)),
        );
      case BookingSessionRecoveryInProgress(:final sessionId):
        return ActiveBookingBanner(
          title: sessionId.isEmpty
              ? 'Sending ride request'
              : 'Checking your request',
          subtitle:
              activeSearch?.trip.destination.name ??
              'Reconnecting to your ride request…',
          tone: ActiveBookingBannerTone.active,
          isLoading: true,
          actionLabel: activeSearch != null ? 'View' : null,
          onAction: activeSearch == null
              ? null
              : () => onOpenFindingDriver(activeSearch),
        );
      case BookingSessionRecoveryFailure(:final message):
        return ActiveBookingBanner(
          title: 'Request needs attention',
          subtitle: message,
          tone: ActiveBookingBannerTone.error,
          icon: AppIcons.alertCircle,
          actionLabel: 'Retry',
          onAction: () => bookingBloc.add(const RestoreActiveBookingEvent()),
        );
      case BookingSearching(
        :final isDirect,
        :final targetDriver,
        :final sessionId,
      ):
        final destination = activeSearch?.trip.destination.name;
        final title = sessionId == null
            ? 'Sending ride request'
            : isDirect
            ? 'Waiting for driver'
            : 'Searching for a driver';
        final subtitle = _waitingSubtitle(
          driverName: targetDriver?.displayName,
          destinationName: destination,
          fallback: sessionId == null
              ? 'Confirming your trip request…'
              : 'Waiting for a driver to respond',
        );
        return ActiveBookingBanner(
          title: title,
          subtitle: subtitle,
          tone: ActiveBookingBannerTone.active,
          isLoading: true,
          actionLabel: activeSearch != null ? 'View' : null,
          onAction: activeSearch == null
              ? null
              : () => onOpenFindingDriver(activeSearch),
        );
      case BookingOffersReceived(
        :final offers,
        :final isDirect,
        :final targetDriver,
      ):
        final destination = activeSearch?.trip.destination.name;
        final title = offers.isNotEmpty
            ? '${offers.length} driver ${offers.length == 1 ? 'offer' : 'offers'}'
            : isDirect
            ? 'Waiting for driver'
            : 'Searching for a driver';
        final subtitle = _waitingSubtitle(
          driverName: targetDriver?.displayName,
          destinationName: destination,
          fallback: offers.isNotEmpty
              ? 'Tap to review available offers'
              : 'Waiting for a driver to accept',
        );
        return ActiveBookingBanner(
          title: title,
          subtitle: subtitle,
          tone: ActiveBookingBannerTone.active,
          isLoading: offers.isEmpty,
          icon: AppIcons.car,
          actionLabel: activeSearch != null ? 'View' : null,
          onAction: activeSearch == null
              ? null
              : () => onOpenFindingDriver(activeSearch),
        );
      case BookingFindingNearbyDrivers(:final trip, :final drivers):
        if (drivers.isNotEmpty) {
          return ActiveBookingBanner(
            title: 'Nearby drivers ready',
            subtitle: '${drivers.first.displayName} • ${trip.destination.name}',
            tone: ActiveBookingBannerTone.active,
            icon: AppIcons.car,
            actionLabel: activeSearch != null ? 'View' : null,
            onAction: activeSearch == null
                ? null
                : () => onOpenFindingDriver(activeSearch),
            onDismiss: () => unawaited(
              onConfirmCancelDriverSearch(bookingBloc, trip.destination.name),
            ),
          );
        }
        return ActiveBookingBanner(
          title: 'Looking for drivers',
          subtitle: 'To ${trip.destination.name}',
          tone: ActiveBookingBannerTone.active,
          isLoading: true,
          actionLabel: activeSearch != null ? 'View' : null,
          onAction: activeSearch == null
              ? null
              : () => onOpenFindingDriver(activeSearch),
          onDismiss: () => unawaited(
            onConfirmCancelDriverSearch(bookingBloc, trip.destination.name),
          ),
        );
      case FindingNearestDriver(:final trip):
        return ActiveBookingBanner(
          title: 'Looking for drivers',
          subtitle: 'To ${trip.destination.name}',
          tone: ActiveBookingBannerTone.active,
          isLoading: true,
          actionLabel: activeSearch != null ? 'View' : null,
          onAction: activeSearch == null
              ? null
              : () => onOpenFindingDriver(activeSearch),
        );
      case NearestDriverFound(:final driver, :final trip):
        return ActiveBookingBanner(
          title: 'Nearby drivers ready',
          subtitle: '${driver.displayName} • ${trip.destination.name}',
          tone: ActiveBookingBannerTone.active,
          icon: AppIcons.car,
          actionLabel: activeSearch != null ? 'View' : null,
          onAction: activeSearch == null
              ? null
              : () => onOpenFindingDriver(activeSearch),
        );
      case BookingFailure():
        if (!state.isNoDriverOrTimedOutFailure ||
            identical(dismissedBookingFailure, state)) {
          return null;
        }
        final retrySearch = bookingBloc.retryableDriverSearch;
        final destination = retrySearch?.trip.destination.name;
        final String title;
        final String subtitle;
        final AppIllustration? illustration;
        final ActiveBookingBannerTone tone;
        if (state.isNoDriverFound) {
          title = 'No driver found';
          subtitle = destination == null
              ? 'No drivers available nearby. Try again.'
              : 'No drivers available for $destination.';
          illustration = AppIllustration.driverNotFound;
          tone = ActiveBookingBannerTone.error;
        } else if (state.isRequestExpired) {
          title = 'No driver accepted';
          subtitle = destination == null
              ? 'No driver accepted your request in time.'
              : 'No driver responded for $destination.';
          illustration = null;
          tone = ActiveBookingBannerTone.warning;
        } else {
          title = 'Driver declined';
          subtitle = state.message;
          illustration = null;
          tone = ActiveBookingBannerTone.warning;
        }
        return ActiveBookingBanner(
          title: title,
          subtitle: subtitle,
          tone: tone,
          icon: state.isRequestExpired ? AppIcons.timer : AppIcons.alertCircle,
          illustration: illustration,
          announceLiveRegion: true,
          actionLabel: retrySearch != null ? 'Retry' : null,
          onAction: retrySearch == null
              ? null
              : () => onRetryDriverSearch(bookingBloc, retrySearch),
          onDismiss: () => onDismissBookingNotice(bookingBloc, state),
        );
    }
  }

  Widget? _buildPendingBookingBanner({
    required BookingDraft draft,
    required BookingDraftCubit draftCubit,
    required TrackDriverState? trackState,
    required BookingBloc? bookingBloc,
  }) {
    if (trackState != null && !trackState.isTerminal && trackState.isTracking) {
      return null;
    }
    if (bookingBloc != null &&
        (bookingBloc.state.isBlockingBooking ||
            bookingBloc.hasActiveDriverSearch)) {
      return null;
    }
    return PendingBookingBanner(
      isAuthenticated: true,
      destinationName: draft.destination.name,
      onContinue: () => unawaited(
        onContinuePendingBooking(
          draft,
          draftCubit,
          trackState: trackState,
          bookingBloc: bookingBloc,
        ),
      ),
      onDismiss: draftCubit.clear,
    );
  }

  String _waitingSubtitle({
    String? driverName,
    String? destinationName,
    required String fallback,
  }) {
    final driver = driverName?.trim() ?? '';
    final destination = destinationName?.trim() ?? '';
    if (driver.isNotEmpty && destination.isNotEmpty) {
      return '$driver • $destination';
    }
    if (destination.isNotEmpty) return 'To $destination';
    if (driver.isNotEmpty) return 'Waiting for $driver';
    return fallback;
  }

  static bool _shouldRebuildForTrackState(
    TrackDriverState previous,
    TrackDriverState current,
  ) {
    return previous.isTerminal != current.isTerminal ||
        previous.isTracking != current.isTracking ||
        previous.isInTransit != current.isInTransit ||
        previous.hasArrived != current.hasArrived ||
        previous.activeDriverName != current.activeDriverName ||
        previous.activeVehicleType != current.activeVehicleType ||
        previous.activeVehiclePlate != current.activeVehiclePlate;
  }

  static bool _shouldRebuildForBookingState(
    BookingBloc bloc,
    BookingState previous,
    BookingState current,
  ) {
    if (previous.runtimeType != current.runtimeType) return true;
    return switch ((previous, current)) {
      (BookingInitial(), BookingInitial()) ||
      (BookingCanceled(), BookingCanceled()) => false,
      (
        BookingDriverMatched(
          rideId: final prevRideId,
          matchResult: final prevMatch,
        ),
        BookingDriverMatched(
          rideId: final currRideId,
          matchResult: final currMatch,
        ),
      ) =>
        prevRideId != currRideId ||
            prevMatch.driverName != currMatch.driverName,
      (
        BookingRideRecovered(rideId: final prevRideId),
        BookingRideRecovered(rideId: final currRideId),
      ) =>
        prevRideId != currRideId,
      (
        BookingSessionRecoveryInProgress(sessionId: final prevId),
        BookingSessionRecoveryInProgress(sessionId: final currId),
      ) =>
        prevId != currId,
      (
        BookingSessionRecoveryFailure(message: final prevMessage),
        BookingSessionRecoveryFailure(message: final currMessage),
      ) =>
        prevMessage != currMessage,
      (
        BookingSearching(
          isDirect: final prevDirect,
          targetDriver: final prevDriver,
          sessionId: final prevSessionId,
        ),
        BookingSearching(
          isDirect: final currDirect,
          targetDriver: final currDriver,
          sessionId: final currSessionId,
        ),
      ) =>
        prevDirect != currDirect ||
            prevDriver?.displayName != currDriver?.displayName ||
            prevSessionId != currSessionId,
      (
        BookingOffersReceived(
          offers: final prevOffers,
          isDirect: final prevDirect,
          targetDriver: final prevDriver,
        ),
        BookingOffersReceived(
          offers: final currOffers,
          isDirect: final currDirect,
          targetDriver: final currDriver,
        ),
      ) =>
        prevOffers.length != currOffers.length ||
            prevDirect != currDirect ||
            prevDriver?.displayName != currDriver?.displayName,
      (
        BookingFindingNearbyDrivers(
          trip: final prevTrip,
          drivers: final prevDrivers,
        ),
        BookingFindingNearbyDrivers(
          trip: final currTrip,
          drivers: final currDrivers,
        ),
      ) =>
        prevTrip.destination.name != currTrip.destination.name ||
            (prevDrivers.isEmpty ? '' : prevDrivers.first.displayName) !=
                (currDrivers.isEmpty ? '' : currDrivers.first.displayName),
      (
        FindingNearestDriver(trip: final prevTrip),
        FindingNearestDriver(trip: final currTrip),
      ) =>
        prevTrip.destination.name != currTrip.destination.name,
      (
        NearestDriverFound(driver: final prevDriver, trip: final prevTrip),
        NearestDriverFound(driver: final currDriver, trip: final currTrip),
      ) =>
        prevDriver.displayName != currDriver.displayName ||
            prevTrip.destination.name != currTrip.destination.name,
      (final BookingFailure prevFailure, final BookingFailure currFailure) =>
        !identical(prevFailure, currFailure) ||
            prevFailure != currFailure ||
            bloc.retryableDriverSearch != null,
      _ => true,
    };
  }
}

class const _WideStatusBanner({required this.child}) extends StatelessWidget {
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return SafeArea(
      top: false,
      left: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
              key: const ValueKey('passenger-wide-status-banner'),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadius.sheet),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
