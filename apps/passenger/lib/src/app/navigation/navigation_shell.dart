import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/floating_tab_bar.dart';
import 'package:passenger/src/app/navigation/guest_action_bar.dart';
import 'package:passenger/src/app/navigation/guest_help_bottom_sheet.dart';
import 'package:passenger/src/app/navigation/widgets/shell_tab_bar_section.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/active_ride_routes.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_cubit.dart';
import 'package:passenger/src/features/active_ride/presentation/bloc/track_driver_state.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/booking/domain/entities/booking_draft.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking_draft/booking_draft_cubit.dart';
import 'package:passenger/src/features/booking/presentation/widgets/cancel_booking_dialog.dart';
import 'package:passenger/src/features/chat/chat_routes.dart';
import 'package:passenger/src/features/inbox/domain/entities/inbox_notification.dart';
import 'package:passenger/src/features/inbox/presentation/bloc/inbox_cubit.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/settings/website_pages.dart';
import 'package:shared_pages/shared_pages.dart';

class TabBranchContainer extends StatelessWidget {
  const TabBranchContainer({
    super.key,
    required this.navigationShell,
    required this.children,
    required this.onNavigationSettled,
    required this.onPagePositionChanged,
    this.allowUserNavigation = true,
  });

  final StatefulNavigationShell navigationShell;
  final List<Widget> children;
  final ValueChanged<int> onNavigationSettled;
  final ValueChanged<double> onPagePositionChanged;
  final bool allowUserNavigation;

  @override
  Widget build(BuildContext context) => AppTabBranchContainer(
    currentIndex: navigationShell.currentIndex,
    onBranchChanged: (index) => navigationShell.goBranch(index),
    onNavigationSettled: onNavigationSettled,
    onPagePositionChanged: onPagePositionChanged,
    allowUserNavigation: allowUserNavigation,
    backgroundColor: context.canvasColor,
    pageViewKey: 'passenger-tab-page-view',
    children: children,
  );
}

class ShellLayout extends StatefulWidget {
  const ShellLayout({
    super.key,
    required this.navigationShell,
    required this.inboxCubit,
    required this.realtimeClient,
    required this.lifecycleCoordinator,
    required this.navigationCoordinator,
    required this.bookingStates,
    this.bookingBloc,
    this.bookingDraftCubit,
    this.trackDriverCubit,
    this.sessionService,
  });
  final StatefulNavigationShell navigationShell;
  final InboxCubit inboxCubit;
  final RealtimeWebSocketClient realtimeClient;
  final AppLifecycleCoordinator lifecycleCoordinator;
  final TabNavigationCoordinator navigationCoordinator;
  final BookingBloc? bookingBloc;
  final BookingDraftCubit? bookingDraftCubit;
  final TrackDriverCubit? trackDriverCubit;
  final SessionStore? sessionService;
  final Stream<BookingState> bookingStates;

  @override
  State<ShellLayout> createState() => _ShellLayoutState();
}

class _ShellLayoutState extends State<ShellLayout> {
  static const _tripNoticeDelay = Duration(seconds: 2);

  Timer? _tripNoticeTimer;
  String? _loadedInboxPassengerId;
  String? _activePassengerId;
  StreamSubscription<RealtimeEvent>? _realtimeSubscription;
  late final StreamSubscription<BookingState> _bookingSubscription;
  late final StreamSubscription<AppLifecycleStatus> _lifecycleSubscription;
  bool _isForeground = true;
  bool _activityTabBarVisible = true;
  bool _isContinuingBookingDraft = false;
  bool _isConfirmingBookingCancel = false;
  BookingFailure? _dismissedBookingFailure;

  @override
  void initState() {
    super.initState();
    _isForeground = widget.lifecycleCoordinator.isForeground;
    _lifecycleSubscription = widget.lifecycleCoordinator.changes.listen(
      _onLifecycleChanged,
    );
    widget.navigationCoordinator.initialize(
      widget.navigationShell.currentIndex,
    );
    widget.navigationCoordinator.addListener(_onNavigationChanged);
    _realtimeSubscription = widget.realtimeClient.events.listen(
      _handleRealtimeEvent,
    );
    _bookingSubscription = (widget.bookingBloc?.stream ?? widget.bookingStates)
        .listen(_handleBookingStateChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _forceHomeForGuest();
        unawaited(_loadInboxNotifications());
      }
    });
  }

  @override
  void dispose() {
    widget.navigationCoordinator.removeListener(_onNavigationChanged);
    unawaited(_lifecycleSubscription.cancel());
    unawaited(_realtimeSubscription?.cancel());
    _tripNoticeTimer?.cancel();
    unawaited(_bookingSubscription.cancel());
    super.dispose();
  }

  void _handleBookingStateChanged(BookingState state) {
    if (!mounted) return;
    if (state is BookingFailure && state.isNoDriverOrTimedOutFailure) {
      if (_dismissedBookingFailure != null || !_activityTabBarVisible) {
        setState(() {
          _dismissedBookingFailure = null;
          _activityTabBarVisible = true;
        });
      }
      unawaited(_loadInboxNotifications(refresh: true));
      return;
    }
    if (state is BookingFindingNearbyDrivers ||
        state is BookingSearching ||
        state is BookingOffersReceived ||
        state is BookingDriverMatched ||
        state is BookingRideRecovered) {
      if (_dismissedBookingFailure != null || !_activityTabBarVisible) {
        setState(() {
          _dismissedBookingFailure = null;
          _activityTabBarVisible = true;
        });
      }
    }
  }

  void _onLifecycleChanged(AppLifecycleStatus status) {
    final isForeground = status == AppLifecycleStatus.foreground;
    if (_isForeground == isForeground) return;
    _isForeground = isForeground;
    if (isForeground && _activePassengerId != null) {
      unawaited(_loadInboxNotifications(refresh: true));
    }
  }

  void _onNavigationChanged() {
    if (!mounted) return;
    setState(() => _activityTabBarVisible = true);
    if (widget.navigationCoordinator.selectedIndex == 2) {
      unawaited(_loadInboxNotifications(refresh: true));
    }
  }

  bool _onActivityScroll(ScrollNotification notification) {
    if (widget.navigationCoordinator.selectedIndex != 1 ||
        MediaQuery.accessibleNavigationOf(context)) {
      return false;
    }
    if (notification.metrics.axis == Axis.horizontal) {
      if (notification is ScrollStartNotification &&
          notification.dragDetails != null &&
          !_activityTabBarVisible) {
        setState(() => _activityTabBarVisible = true);
      }
      return false;
    }
    bool? visible;
    if (notification.metrics.extentBefore <= 0) {
      visible = true;
    } else if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null) {
      final scrollDelta = notification.scrollDelta;
      if (scrollDelta != null && scrollDelta != 0) {
        visible = scrollDelta < 0;
      }
    } else if (notification is UserScrollNotification) {
      visible = switch (notification.direction) {
        ScrollDirection.forward => true,
        ScrollDirection.reverse when notification.metrics.maxScrollExtent > 0 =>
          false,
        _ => null,
      };
    }
    if (visible case final nextVisible?
        when nextVisible != _activityTabBarVisible) {
      setState(() => _activityTabBarVisible = nextVisible);
    }
    return false;
  }

  Future<void> _loadInboxNotifications({bool refresh = false}) async {
    final sessionState = BlocProvider.of<SessionBloc>(context).state;
    if (sessionState is! AuthenticatedSession || widget.inboxCubit.isClosed) {
      return;
    }
    _activePassengerId = sessionState.passengerId;
    if (!refresh && sessionState.passengerId == _loadedInboxPassengerId) return;
    _loadedInboxPassengerId = sessionState.passengerId;
    await widget.inboxCubit.loadNotifications(sessionState.passengerId);
  }

  void _refreshInboxAfterTripNotice() {
    _tripNoticeTimer?.cancel();
    _tripNoticeTimer = Timer(_tripNoticeDelay, () {
      if (mounted && _isForeground && _activePassengerId != null) {
        unawaited(_loadInboxNotifications(refresh: true));
      }
    });
  }

  void _handleRealtimeEvent(RealtimeEvent event) {
    if (!_isForeground) return;
    final passengerId = _activePassengerId;
    if (passengerId == null) return;
    if (event.envelope.scope.passengerId != passengerId) return;
    if (event is RideMatchedEvent || event is RideStatusChangedEvent) {
      _refreshInboxAfterTripNotice();
      return;
    }
    if (event is! ChatMessageCreatedEvent) return;
    final senderId = SafeParse.toStringValue(
      event.envelope.payload['sender_id'],
    );
    if (senderId.isEmpty || senderId == passengerId) return;
    final roomId = event.envelope.scope.roomId?.trim() ?? '';
    if (roomId.isEmpty || GoRouter.of(context).isChatOpen(roomId)) return;
    final text = SafeParse.toStringValue(event.envelope.payload['text']).trim();
    final message = switch (text) {
      '' when event.envelope.payload['has_image'] == true => 'Sent a photo',
      '' => 'Tap to read it.',
      _ => text,
    };
    final receivedAt = event.envelope.occurredAt.toLocal();
    widget.inboxCubit.addLocalNotification(
      InboxNotification(
        id: event.envelope.id,
        title: 'New message from your driver',
        message: message,
        timestamp: receivedAt,
        type: 'chat',
        isRead: false,
        roomId: roomId,
        userId: passengerId,
        peerId: senderId,
        peerName: 'Driver',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = widget.navigationCoordinator.selectedIndex;
    final isAuthenticated = context.select<SessionBloc, bool>(
      (bloc) => bloc.state.isAuthenticated,
    );
    final isWide = MediaQuery.sizeOf(context).width >= AppLayout.wideBreakpoint;
    return BlocListener<SessionBloc, SessionState>(
      listenWhen: (_, current) =>
          current is AuthenticatedSession ||
          current is GuestSession ||
          current is SessionFailure,
      listener: (_, state) {
        switch (state) {
          case AuthenticatedSession():
            unawaited(_loadInboxNotifications());
          case SessionFailure(:final message):
            _forceHomeForGuest();
            _loadedInboxPassengerId = null;
            _activePassengerId = null;
            if (!widget.inboxCubit.isClosed) {
              widget.inboxCubit.clearSessionData();
            }
            AppSnackBar.show(context, message, isError: true);
          case GuestSession(:final wasExpired):
            _forceHomeForGuest();
            _loadedInboxPassengerId = null;
            _activePassengerId = null;
            if (!widget.inboxCubit.isClosed) {
              widget.inboxCubit.clearSessionData();
            }
            if (wasExpired) {
              AppSnackBar.show(
                context,
                'Session expired. Sign in again.',
                tone: AppSnackBarTone.warning,
              );
            }
          case SessionLoading():
            break;
        }
      },
      child: PopScope(
        canPop: widget.navigationCoordinator.canPop,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          final previousIndex = widget.navigationCoordinator
              .goBackToPreviousTab();
          widget.navigationShell.goBranch(previousIndex);
        },
        child: Column(
          children: [
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: false,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Scaffold(
                      extendBody: true,
                      body: NotificationListener<ScrollNotification>(
                        onNotification: _onActivityScroll,
                        child: isWide && isAuthenticated
                            ? Row(
                                children: [
                                  ShellNavigationRail(
                                    selectedIndex: selectedIndex,
                                    onDestinationSelected: _onItemTapped,
                                    inboxCubit: widget.inboxCubit,
                                    profileCubit: _resolveProfileCubit(context),
                                  ),
                                  const VerticalDivider(width: 1),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Expanded(child: widget.navigationShell),
                                        _buildShellSection(
                                          context,
                                          selectedIndex: selectedIndex,
                                          bannerOnly: true,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : widget.navigationShell,
                      ),
                      bottomNavigationBar: _buildBottomBar(
                        context,
                        isAuthenticated: isAuthenticated,
                        isWide: isWide,
                        selectedIndex: selectedIndex,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget? _buildBottomBar(
    BuildContext context, {
    required bool isAuthenticated,
    required bool isWide,
    required int selectedIndex,
  }) {
    if (!isAuthenticated) {
      return GuestActionBar(
        onSignUp: () => unawaited(const SignUpRoute().push<void>(context)),
        onSignIn: () => unawaited(const SignInRoute().push<void>(context)),
        onHelp: () => unawaited(_openGuestHelp(context)),
      );
    }
    if (isWide) return null;

    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final visible =
        selectedIndex != 1 ||
        _activityTabBarVisible ||
        MediaQuery.accessibleNavigationOf(context);

    return ExcludeSemantics(
      excluding: !visible,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          key: const ValueKey('passenger-tab-bar-visibility'),
          offset: visible ? Offset.zero : const Offset(0, 1),
          duration: AppMotion.resolveDuration(context, AppMotion.fast),
          curve: AppMotion.easeOut,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomPadding + 10),
            child: FractionallySizedBox(
              widthFactor: 0.86,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: _buildShellSection(
                  context,
                  selectedIndex: selectedIndex,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShellSection(
    BuildContext context, {
    required int selectedIndex,
    bool bannerOnly = false,
  }) {
    return ShellTabBarSection(
      selectedIndex: selectedIndex,
      onDestinationSelected: _onItemTapped,
      inboxCubit: widget.inboxCubit,
      profileCubit: _resolveProfileCubit(context),
      pagePosition: widget.navigationCoordinator.pagePosition,
      trackCubit: _resolveTrackDriverCubit(context),
      bookingBloc: _resolveBookingBloc(context),
      bookingDraftCubit: _resolveBookingDraftCubit(context),
      dismissedBookingFailure: _dismissedBookingFailure,
      onResumeRide: _resumeFromShell,
      onResumeMatchedRide: _resumeMatchedRideFromShell,
      onOpenFindingDriver: _openFindingDriverFromShell,
      onRetryDriverSearch: _retryDriverSearchFromShell,
      onConfirmCancelDriverSearch: _confirmCancelDriverSearch,
      onDismissBookingNotice: _dismissBookingNotice,
      onContinuePendingBooking: _continuePendingBookingFromShell,
      bannerOnly: bannerOnly,
    );
  }

  Future<void> _openGuestHelp(BuildContext context) async {
    final action = await showGuestHelpBottomSheet(context);
    if (!context.mounted || action == null) return;
    switch (action) {
      case GuestHelpAction.resetPassword:
        unawaited(const ForgotPasswordRoute().push<void>(context));
      case GuestHelpAction.termsOfService:
        unawaited(openWebsitePage(context, AppWebsitePage.terms));
    }
  }

  TrackDriverCubit? _resolveTrackDriverCubit(BuildContext context) {
    if (widget.trackDriverCubit != null) return widget.trackDriverCubit;
    try {
      return BlocProvider.of<TrackDriverCubit>(context);
    } catch (_) {
      return null;
    }
  }

  ProfileCubit? _resolveProfileCubit(BuildContext context) {
    try {
      return BlocProvider.of<ProfileCubit>(context);
    } catch (_) {
      return null;
    }
  }

  BookingBloc? _resolveBookingBloc(BuildContext context) {
    if (widget.bookingBloc != null) return widget.bookingBloc;
    try {
      return BlocProvider.of<BookingBloc>(context);
    } catch (_) {
      return null;
    }
  }

  BookingDraftCubit? _resolveBookingDraftCubit(BuildContext context) {
    if (widget.bookingDraftCubit != null) return widget.bookingDraftCubit;
    try {
      return BlocProvider.of<BookingDraftCubit>(context);
    } catch (_) {
      return null;
    }
  }

  Future<void> _continuePendingBookingFromShell(
    BookingDraft draft,
    BookingDraftCubit draftCubit, {
    required TrackDriverState? trackState,
    required BookingBloc? bookingBloc,
  }) async {
    if (!mounted || _isContinuingBookingDraft) return;
    if (trackState != null && !trackState.isTerminal && trackState.isTracking) {
      return;
    }
    if (bookingBloc != null &&
        (bookingBloc.state.isBlockingBooking ||
            bookingBloc.hasActiveDriverSearch)) {
      return;
    }
    _isContinuingBookingDraft = true;
    try {
      final pickupAddress = draft.pickupAddress;
      final position = LocationService.lastPosition;
      draftCubit.clear();
      await RideSelectionRoute(
        pickupAddress: pickupAddress != null && pickupAddress.isNotEmpty
            ? pickupAddress
            : null,
        pickupLat: position?.latitude,
        pickupLng: position?.longitude,
        $extra: RideSelectionRouteExtra(
          destination: draft.destination,
          tipAmount: draft.tipAmount,
          notes: draft.notes,
          passengerCount: draft.passengerCount,
        ),
      ).push<void>(context);
    } finally {
      _isContinuingBookingDraft = false;
    }
  }

  Future<void> _confirmCancelDriverSearch(
    BookingBloc bookingBloc,
    String destinationName,
  ) async {
    if (!mounted || _isConfirmingBookingCancel) return;
    _isConfirmingBookingCancel = true;
    final confirmed = await showCancelBookingDialog(
      context,
      isActiveRequest: false,
      destinationName: destinationName,
    );
    _isConfirmingBookingCancel = false;
    if (!mounted || !confirmed) return;
    final state = bookingBloc.state;
    if (state is BookingFindingNearbyDrivers ||
        state is FindingNearestDriver ||
        state is NearestDriverFound) {
      bookingBloc.add(const CancelBookingEvent());
    }
  }

  void _retryDriverSearchFromShell(
    BookingBloc bookingBloc,
    ActiveDriverSearch search,
  ) {
    if (!mounted) return;
    bookingBloc.add(
      StartNearbyDriverSearchEvent(
        trip: search.trip,
        pickupLat: search.pickupLat,
        pickupLng: search.pickupLng,
        distanceKm: search.distanceKm,
        durationMinutes: search.durationMinutes,
      ),
    );
  }

  void _openFindingDriverFromShell(ActiveDriverSearch search) {
    if (!mounted) return;
    final trip = search.trip;
    unawaited(
      FindingDriverRoute(
        $extra: FindingDriverRouteExtra(
          fare: trip.fare,
          destination: trip.destination,
          distance: trip.distance,
          duration: trip.duration,
          distanceKm: search.distanceKm,
          durationMinutes: search.durationMinutes,
          pickupAddress: trip.pickupAddress,
          pickupLat: search.pickupLat,
          pickupLng: search.pickupLng,
          passengerNote: trip.passengerNote,
          fareDiscount: trip.fareDiscount,
          passengerCount: trip.passengerCount,
        ),
      ).push<void>(context),
    );
  }

  Future<void> _resumeMatchedRideFromShell(String? rideId) async {
    if (!mounted) return;
    final trimmed = rideId?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      unawaited(
        TrackDriverRoute($extra: TrackDriverRouteExtra.rideId(trimmed))
            .push<void>(context),
      );
      return;
    }
    await _resumeFromShell();
  }

  void _dismissBookingNotice(BookingBloc bookingBloc, BookingFailure failure) {
    setState(() => _dismissedBookingFailure = failure);
    bookingBloc.add(const ResetBookingEvent());
  }

  Future<void> _resumeFromShell() async {
    if (!mounted) return;
    final session = widget.sessionService;
    String? activeRideId;
    try {
      activeRideId = await session?.readActiveRideId();
    } catch (_) {}
    if (!mounted) return;
    if (activeRideId != null && activeRideId.trim().isNotEmpty) {
      unawaited(
        TrackDriverRoute(
          $extra: TrackDriverRouteExtra.rideId(activeRideId.trim()),
        ).push<void>(context),
      );
    }
  }

  void _onItemTapped(int index) {
    if (!BlocProvider.of<SessionBloc>(context).state.isAuthenticated) {
      _forceHomeForGuest();
      return;
    }
    if (widget.navigationCoordinator.selectedIndex == index) return;
    widget.navigationCoordinator.commit(index);
    widget.navigationShell.goBranch(index);
  }

  void _forceHomeForGuest() {
    if (!mounted ||
        BlocProvider.of<SessionBloc>(context).state.isAuthenticated ||
        widget.navigationShell.currentIndex == 0) {
      return;
    }
    widget.navigationCoordinator.commit(0);
    widget.navigationShell.goBranch(0);
  }
}
