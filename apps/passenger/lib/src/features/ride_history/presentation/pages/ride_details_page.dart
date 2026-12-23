import 'dart:async';
import 'dart:developer' as developer;

import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart' hide Route;
import 'package:passenger/src/app/navigation/safe_navigation.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/active_ride/presentation/widgets/safety_report_sheet.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/chat/chat_routes.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_details/ride_details_cubit.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/lost_item_sheet.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/ride_details_sections.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';
import 'package:passenger/src/features/ride_history/ride_history_routes.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:url_launcher/url_launcher.dart';

class RideDetailsPage extends StatefulWidget {
  const RideDetailsPage({
    super.key,
    required this.trackRepository,
    required this.sessionService,
    required this.profileRepository,
    this.detailsCubit,
    this.ride,
    this.rideId,
    this.initialRide,
    this.showRatingAction = true,
  });

  final bool showRatingAction;
  final RideHistory? ride;
  final String? rideId;
  final RideSnapshot? initialRide;
  final TrackRepository trackRepository;
  final SessionStore sessionService;
  final DriverProfileRepository profileRepository;
  final RideDetailsCubit? detailsCubit;

  @override
  State<RideDetailsPage> createState() => _RideDetailsPageState();
}

bool canBookRideAgain(RideHistory ride, String status) {
  final finished =
      status == 'completed' || status == 'cancelled' || status == 'canceled';
  final hasDestination =
      ride.destLat.isFinite &&
      ride.destLng.isFinite &&
      (ride.destLat != 0 || ride.destLng != 0);
  return finished && hasDestination;
}

class _RideDetailsPageState extends State<RideDetailsPage> {
  late final RideDetailsCubit _detailsCubit;
  bool _isBookingAgain = false;

  Future<void> _bookAgain(RideHistory ride) async {
    if (_isBookingAgain) return;
    _isBookingAgain = true;
    try {
      final position = LocationService.lastPosition;
      await RideSelectionRoute(
        pickupLat: position?.latitude,
        pickupLng: position?.longitude,
        $extra: RideSelectionRouteExtra(
          destination: Place(
            id: 'ride_${ride.id}',
            name: ride.destination,
            fullAddress: ride.destination,
            latitude: ride.destLat,
            longitude: ride.destLng,
          ),
        ),
      ).push<void>(context);
    } finally {
      _isBookingAgain = false;
    }
  }

  late final bool _ownsDetailsCubit;
  String? _contactError;
  bool _hasReportedSafetyIssue = false;
  LostItemReport? _lostItem;
  bool _hasRequestedLostItem = false;

  String? get _rideId =>
      widget.ride?.id ?? widget.initialRide?.id ?? widget.rideId;

  @override
  void initState() {
    super.initState();
    _ownsDetailsCubit = widget.detailsCubit == null;
    _detailsCubit =
        widget.detailsCubit ??
        RideDetailsCubit(
          repository: widget.trackRepository,
          sessionService: widget.sessionService,
          profileRepository: widget.profileRepository,
        );
    final rideId = _rideId;
    if (rideId != null) {
      unawaited(_detailsCubit.load(rideId));
      _loadReviewIfEligible(_detailsCubit.state);
      _loadLostItemIfEligible(_detailsCubit.state);
    }
  }

  void _loadLostItemIfEligible(RideDetailsState state) {
    if (_hasRequestedLostItem) return;
    final status =
        (state.ride ?? widget.initialRide)?.status ?? widget.ride?.status;
    final rideId = state.rideId.isNotEmpty ? state.rideId : _rideId;
    if (rideId == null || status?.toLowerCase() != 'completed') return;
    _hasRequestedLostItem = true;
    unawaited(_loadLostItem(rideId));
  }

  Future<void> _loadLostItem(String rideId) async {
    final result = await widget.trackRepository.fetchLostItem(rideId);
    if (!mounted) return;
    result.fold((_) {}, (report) {
      if (report != null) setState(() => _lostItem = report);
    });
  }

  Future<void> _reportLostItem(String rideId) async {
    final report = await showLostItemSheet(
      context,
      onSubmit: (description) async {
        final result = await widget.trackRepository.reportLostItem(
          rideId: rideId,
          description: description,
        );
        return result.fold(
          (failure) => (null, failure.message),
          (report) => (report, null),
        );
      },
    );
    if (report != null && mounted) setState(() => _lostItem = report);
  }

  void _loadReviewIfEligible(RideDetailsState state) {
    if (state.hasLoadedReview ||
        state.isLoadingReview ||
        state.submittedReview != null ||
        state.reviewErrorMessage != null) {
      return;
    }
    final ride = state.ride ?? widget.initialRide;
    final status = ride?.status ?? widget.ride?.status;
    final driverId = ride?.driverId ?? widget.ride?.driverId;
    final rideId = state.rideId.isNotEmpty ? state.rideId : _rideId;
    if (rideId == null ||
        status?.toLowerCase() != 'completed' ||
        driverId?.trim().isNotEmpty != true) {
      return;
    }
    unawaited(_detailsCubit.loadMyReview(rideId));
  }

  @override
  void dispose() {
    if (_ownsDetailsCubit) {
      unawaited(_detailsCubit.close());
    }
    super.dispose();
  }

  Future<void> _openDriverChat(RideDetailsState state) async {
    final rideId = _rideId;
    if (rideId == null || state.passengerId.isEmpty) return;

    final driverId = _chatDriverId(state);
    if (driverId == null) return;

    try {
      if (mounted) {
        unawaited(
          DriverChatRoute(
            $extra: DriverChatRouteExtra(
              roomId: rideId,
              userId: state.passengerId,
              peerId: driverId,
              peerName: SafeParse.toStringValue(
                _firstPresent([
                  state.counterparty?.name,
                  state.ride?.driverName,
                  widget.initialRide?.driverName,
                  widget.ride?.driverName,
                ]),
                'Driver',
              ),
            ),
          ).push<void>(context),
        );
      }
    } catch (error, stackTrace) {
      developer.log(
        'Unable to open the driver chat for ride $rideId.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  bool _hasDriverChat(RideDetailsState state) {
    return _rideId != null &&
        state.passengerId.isNotEmpty &&
        _chatDriverId(state) != null;
  }

  String? _chatDriverId(RideDetailsState state) => _firstPresent([
    state.counterparty?.userId,
    state.ride?.driverId,
    widget.initialRide?.driverId,
    widget.ride?.driverId,
  ]);

  static String? _firstPresent(List<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }

  Future<void> _callDriver(RideDetailsState state) async {
    final counterparty = state.counterparty;
    if (!state.canContactCounterparty ||
        counterparty == null ||
        !counterparty.contactAllowed ||
        counterparty.phone.trim().isEmpty) {
      return;
    }
    if (_contactError != null) {
      setState(() => _contactError = null);
    }
    final callUri = phoneCallUri(counterparty.phone);
    if (callUri == null) return;
    try {
      final opened = await launchUrl(callUri);
      if (!opened && mounted) {
        setState(
          () => _contactError =
              'Unable to open the phone app. Try messaging your driver.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _contactError =
              'Unable to open the phone app. Try messaging your driver.',
        );
      }
    }
  }

  Future<void> _reportSafetyIssue({
    required String rideId,
    required String driverName,
    required String vehiclePlate,
    required String vehicleType,
  }) async {
    final submitted = await showSafetyReportSheet(
      context,
      rideId: rideId,
      driverName: driverName,
      vehiclePlate: vehiclePlate,
      vehicleType: vehicleType,
      trackRepository: widget.trackRepository,
    );
    if (submitted && mounted) {
      setState(() => _hasReportedSafetyIssue = true);
    }
  }

  String? _receiptDate(
    BuildContext context,
    RideSnapshot? snapshot,
    RideHistory? ride,
  ) {
    final date =
        snapshot?.completedAt ??
        ride?.recordedAt ??
        DateTime.tryParse(ride?.date ?? '');
    if (date == null) {
      final fallback = ride?.date.trim() ?? '';
      return fallback.isNotEmpty ? fallback : null;
    }
    final local = date.toLocal();
    final labels = MaterialLocalizations.of(context);
    return '${labels.formatMediumDate(local)} · ${labels.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RideDetailsCubit, RideDetailsState>(
      bloc: _detailsCubit,
      listenWhen: (previous, current) =>
          previous.ride != current.ride || previous.rideId != current.rideId,
      listener: (_, state) {
        _loadReviewIfEligible(state);
        _loadLostItemIfEligible(state);
      },
      builder: (context, state) {
        final ride = widget.ride;
        final snapshot = state.ride ?? widget.initialRide;
        final counterparty = state.counterparty;
        final rideId = _rideId;
        final fare =
            snapshot?.farePesos ??
            (ride == null
                ? null
                : double.tryParse(
                    ride.price.replaceAll(RegExp(r'[^0-9.\-]'), ''),
                  ));
        final status = (snapshot?.status ?? ride?.status ?? 'unknown')
            .toLowerCase();
        final isCompleted = status == 'completed';
        final reference =
            snapshot?.bookingReference ?? ride?.bookingReference ?? '';
        final driverName =
            counterparty?.name ??
            ride?.displayDriverName ??
            snapshot?.displayDriverName ??
            'Driver';

        final colors = context.colorScheme;
        const sectionDivider = Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Divider(height: 1),
        );
        final statusLabel = switch (status) {
          'completed' => 'Completed',
          'cancelled' || 'canceled' => 'Cancelled',
          'assigned' || 'accepted' => 'Awaiting pickup',
          'arrived' => 'At pickup',
          'in_transit' => 'In progress',
          'requested' => 'Requested',
          _ => 'Unknown',
        };

        return TripReceiptLayout(
          dateLabel: _receiptDate(context, snapshot, ride),
          onBack: () => context.popOrGoRoute(const HomeRoute()),
          child: snapshot == null && ride == null
              ? _buildInitialReceiptState(context, state, rideId)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.errorMessage case final errorMessage?)
                      if (rideId != null) ...[
                        AppErrorBanner(
                          message: errorMessage,
                          onRetry: () => unawaited(
                            _detailsCubit.load(rideId, force: true),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                    if (reference.trim().isNotEmpty) ...[
                      TripReference(
                        id: reference,
                        expanded: true,
                        compact: true,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    RideDetailsDriverSection(
                      driverId: ride?.driverId ?? snapshot?.driverId,
                      driverName: driverName,
                      vehicleSummary:
                          ride?.displayVehicleSummary ??
                          snapshot?.displayVehicleSummary ??
                          'Vehicle details unavailable',
                      showLostFoundChat: state.canContactCounterparty,
                      showChatHistory: _hasDriverChat(state),
                      canCallDriver:
                          counterparty?.phone.trim().isNotEmpty == true,
                      contactError: _contactError,
                      onMessageDriver: () => unawaited(_openDriverChat(state)),
                      onCallDriver: () => unawaited(_callDriver(state)),
                      onViewChatHistory: () =>
                          unawaited(_openDriverChat(state)),
                    ),
                    sectionDivider,
                    RideDetailsRouteSection(
                      statusLabel: statusLabel,
                      isCompleted: isCompleted,
                      pickupLabel:
                          ride?.pickup ??
                          snapshot?.pickupName ??
                          'Pickup location',
                      dropoffLabel:
                          ride?.destination ??
                          snapshot?.dropoffName ??
                          'Destination location',
                      pickupLatitude:
                          ride?.pickupLat ?? snapshot?.pickupLatitude,
                      pickupLongitude:
                          ride?.pickupLng ?? snapshot?.pickupLongitude,
                      dropoffLatitude:
                          ride?.destLat ?? snapshot?.dropoffLatitude,
                      dropoffLongitude:
                          ride?.destLng ?? snapshot?.dropoffLongitude,
                      distanceKm: snapshot?.distanceKm,
                      durationMinutes: snapshot?.durationMinutes,
                    ),
                    if (isCompleted &&
                        snapshot != null &&
                        snapshot.driverId?.isNotEmpty == true &&
                        rideId != null) ...[
                      if (state.submittedReview case final review?) ...[
                        sectionDivider,
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ride rating',
                                style: context.textStyles.bodyLarge?.copyWith(
                                  color: colors.onSurface,
                                  fontWeight: AppFontWeight.strong,
                                ),
                              ),
                            ),
                            Text(
                              review.rating.toStringAsFixed(0),
                              style: context.textStyles.titleSmall?.tabular
                                  .copyWith(color: colors.onSurface),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            AppIcon(
                              AppIcons.starFilled,
                              size: 18,
                              color: context.semanticColors.rating,
                            ),
                          ],
                        ),
                      ] else if (widget.showRatingAction &&
                          state.hasLoadedReview &&
                          !state.isLoadingReview &&
                          state.reviewErrorMessage == null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () async {
                              await TripCompletionRoute(
                                $extra: TripCompletionRouteExtra(
                                  ride: snapshot,
                                  returnToReceipt: true,
                                ),
                              ).push<void>(context);
                              if (mounted) {
                                await _detailsCubit.loadMyReview(
                                  rideId,
                                  refresh: true,
                                );
                              }
                            },
                            style:
                                AppQuietInteraction.textButtonStyle(
                                  colors,
                                  foregroundColor: colors.onSurface,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                  ),
                                ).copyWith(
                                  minimumSize: const WidgetStatePropertyAll(
                                    Size(0, AppSize.minimumTouchTarget),
                                  ),
                                  backgroundColor: WidgetStatePropertyAll(
                                    colors.surfaceContainerHighest,
                                  ),
                                  shape: WidgetStatePropertyAll(
                                    RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.md,
                                      ),
                                    ),
                                  ),
                                ),
                            icon: AppIcon(
                              AppIcons.star,
                              size: 18,
                              color: colors.onSurface,
                            ),
                            label: const Text('Rate this ride'),
                          ),
                        ),
                      ],
                    ],
                    if (isCompleted) ...[
                      sectionDivider,
                      RideDetailsFareBreakdown(snapshot: snapshot, fare: fare),
                    ],
                    if (ride != null && canBookRideAgain(ride, status)) ...[
                      const SizedBox(height: AppSpacing.xl),
                      FilledButton(
                        key: const ValueKey<String>('passenger-book-again'),
                        onPressed: () => unawaited(_bookAgain(ride)),
                        style: AppQuietInteraction.filledButtonStyle(context),
                        child: const Text('Book again'),
                      ),
                    ],
                    const Padding(
                      padding: EdgeInsets.only(
                        top: AppSpacing.xl,
                        bottom: AppSpacing.sm,
                      ),
                      child: Divider(height: 1),
                    ),
                    if (isCompleted && rideId != null && rideId.isNotEmpty)
                      if (_lostItem case final lostItem?) ...[
                        RideDetailsLostItemStatus(report: lostItem),
                        const SizedBox(height: AppSpacing.sm),
                      ] else
                        AppSettingsNavigationTile(
                          key: const ValueKey('passenger-report-lost-item'),
                          icon: AppIcons.lifeBuoy,
                          title: 'Report a lost item',
                          onTap: () => unawaited(_reportLostItem(rideId)),
                        ),
                    if (_hasReportedSafetyIssue)
                      Container(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: Semantics(
                          container: true,
                          liveRegion: true,
                          child: Container(
                            key: const ValueKey(
                              'passenger-safety-issue-reported',
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: context.semanticColors.successContainer,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Text(
                              'Issue reported',
                              style: context.textStyles.labelLarge?.copyWith(
                                color:
                                    context.semanticColors.onSuccessContainer,
                              ),
                            ),
                          ),
                        ),
                      )
                    else if (rideId != null && rideId.isNotEmpty)
                      AppSettingsNavigationTile(
                        icon: AppIcons.flag,
                        title: 'Report an issue',
                        onTap: () => unawaited(
                          _reportSafetyIssue(
                            rideId: rideId,
                            driverName: driverName,
                            vehiclePlate:
                                ride?.vehiclePlate ??
                                snapshot?.plateNumber ??
                                '',
                            vehicleType:
                                ride?.vehicleType ??
                                snapshot?.vehicleType ??
                                '',
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildInitialReceiptState(
    BuildContext context,
    RideDetailsState state,
    String? rideId,
  ) {
    if (state.isLoading) {
      return const ExcludeSemantics(
        child: Skeletonizer.zone(
          key: ValueKey<String>('passenger-ride-details-loading-skeleton'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Bone.circle(size: 48),
                  SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Bone.text(width: 140, fontSize: 16),
                        SizedBox(height: 6),
                        Bone.text(width: 110, fontSize: 12),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppSpacing.xxl),
              Bone.square(
                size: 180,
                borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
              ),
              SizedBox(height: AppSpacing.xl),
              Bone.multiText(lines: 3, fontSize: 14),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxxl),
      child: AppRetryErrorView(
        illustration: AppIllustration.offline,
        title: 'Unable to load receipt',
        message:
            state.errorMessage ?? 'Trip details are unavailable right now.',
        actionLabel: rideId == null ? 'Back to Activity' : 'Retry',
        onRetry: rideId == null
            ? () => context.popOrGoRoute(const RideHistoryRoute())
            : () => unawaited(_detailsCubit.load(rideId, force: true)),
      ),
    );
  }
}
