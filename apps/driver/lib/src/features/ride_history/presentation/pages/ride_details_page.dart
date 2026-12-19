import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/formatters/value_formatters.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/active_ride/presentation/widgets/safety_report_sheet.dart';
import 'package:driver/src/features/chat/chat_routes.dart';
import 'package:driver/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const TripDetailPage({
  super.key,
  required this.trip,
  required this.sessionService,
  this.rideRepository,
}) extends StatefulWidget {
  final Map<String, dynamic> trip;
  final SessionStore sessionService;
  final RideRepository? rideRepository;

  @override
  State<TripDetailPage> createState() => _TripDetailPageState();
}

class _TripDetailPageState extends State<TripDetailPage> {
  static const _passengerContactWindow = Duration(hours: 24);

  bool _isContactingPassenger = false;
  String? _chatFeedbackMessage;

  String get _passengerName =>
      valueAsString(widget.trip['passenger_name']) ?? 'Passenger';

  String? get _passengerFeedback =>
      valueAsString(widget.trip['passenger_feedback']);

  double? get _passengerRating {
    final value = widget.trip['passenger_rating'];
    if (value is num && value.isFinite && value > 0) return value.toDouble();
    return double.tryParse(valueAsString(value) ?? '');
  }

  bool get _canContactPassenger {
    final status = (valueAsString(widget.trip['status']) ?? '').toLowerCase();
    if (status == 'assigned' ||
        status == 'accepted' ||
        status == 'arrived' ||
        status == 'in_transit') {
      return true;
    }
    if (status != 'completed') return false;

    final completedAtValue = valueAsString(widget.trip['completed_at']);
    if (completedAtValue == null) return false;
    final completedAt = DateTime.tryParse(completedAtValue);
    if (completedAt == null) return false;
    final age = DateTime.now().toUtc().difference(completedAt.toUtc());
    return !age.isNegative && age <= _passengerContactWindow;
  }

  Future<void> _contactPassenger() async {
    if (_isContactingPassenger || !_canContactPassenger) return;

    final passengerId = valueAsString(widget.trip['passenger_id']);
    final tripId = valueAsString(widget.trip['id']);
    if (passengerId == null || tripId == null) {
      _showChatFeedback('Chat is unavailable. Please try again.');
      return;
    }

    setState(() {
      _isContactingPassenger = true;
      _chatFeedbackMessage = null;
    });

    final driverId = await widget.sessionService.readDriverId() ?? '';
    if (driverId.isEmpty) {
      if (mounted) {
        setState(() {
          _isContactingPassenger = false;
          _chatFeedbackMessage = 'Chat is unavailable. Please sign in again.';
        });
      }
      return;
    }

    try {
      if (!mounted) return;
      await DriverChatRoute(
        $extra: DriverChatRouteExtra(
          roomId: tripId,
          userId: driverId,
          peerId: passengerId,
          peerName: _passengerName,
        ),
      ).push<void>(context);
    } catch (_) {
      if (!mounted) return;
      _showChatFeedback('Chat is unavailable right now. Please try again.');
    } finally {
      if (mounted) setState(() => _isContactingPassenger = false);
    }
  }

  void _showChatFeedback(String message) {
    if (!mounted || AppNetworkStatusScope.isUnavailableOf(context)) return;
    setState(() => _chatFeedbackMessage = message);
  }

  String _formatDate(String isoString, {required bool use24HourClock}) {
    try {
      final date = DateTime.parse(isoString).toLocal();
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final minute = date.minute.toString().padLeft(2, '0');
      final String time;
      if (use24HourClock) {
        time = '${date.hour.toString().padLeft(2, '0')}:$minute';
      } else {
        final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
        time = '$hour:$minute ${date.hour >= 12 ? 'PM' : 'AM'}';
      }
      return '${months[date.month - 1]} ${date.day}, ${date.year} at $time';
    } catch (_) {
      return 'Past trip';
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = (valueAsString(widget.trip['status']) ?? '').toLowerCase();
    final canContactPassenger = _canContactPassenger;
    final isCompleted = status == 'completed';
    final isCanceled = status == 'canceled' || status == 'cancelled';
    final fromName = valueAsString(widget.trip['pickup_name']) ?? 'Pickup';
    final toName = valueAsString(widget.trip['dropoff_name']) ?? 'Drop-off';
    final fare = fareInPesos(widget.trip);

    final tripId = valueAsString(widget.trip['id']) ?? '';
    final dateValue =
        valueAsString(widget.trip['completed_at']) ??
        valueAsString(widget.trip['created_at']) ??
        '';
    final reference = valueAsString(widget.trip['booking_reference']) ?? '';

    return TripReceiptLayout(
      dateLabel: _formatDate(
        dateValue,
        use24HourClock: MediaQuery.alwaysUse24HourFormatOf(context),
      ),
      onBack: () => context.pop(),
      child: Builder(
        builder: (context) {
          final colorScheme = context.colorScheme;
          final textStyles = context.textStyles;
          final statusColor = isCompleted
              ? context.semanticColors.success
              : isCanceled
              ? colorScheme.error
              : colorScheme.onSurfaceVariant;
          final statusLabel = isCompleted
              ? 'Completed'
              : isCanceled
              ? 'Canceled'
              : sentenceCase(status, 'Past trip');
          final hairline = Divider(
            height: 1,
            thickness: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (reference.isNotEmpty) ...[
                TripReference(id: reference, expanded: true, compact: true),
                const SizedBox(height: AppSpacing.md),
                hairline,
                const SizedBox(height: AppSpacing.xl),
              ],
              const _SectionHeader(label: 'Passenger'),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLowest,
                        shape: BoxShape.circle,
                        border: Border.all(color: colorScheme.outlineVariant),
                      ),
                      alignment: Alignment.center,
                      child: AppIcon(
                        AppIcons.account,
                        size: 18,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      _passengerName,
                      style: textStyles.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (canContactPassenger)
                    IconButton(
                      key: const ValueKey('driver-trip-contact-passenger'),
                      tooltip: 'Message passenger',
                      onPressed: _isContactingPassenger
                          ? null
                          : _contactPassenger,
                      style:
                          AppQuietInteraction.iconButtonStyle(
                            colorScheme,
                            shape: const CircleBorder(),
                          ).copyWith(
                            backgroundColor: WidgetStatePropertyAll(
                              colorScheme.surfaceContainerLowest,
                            ),
                            side: WidgetStatePropertyAll(
                              BorderSide(color: colorScheme.outlineVariant),
                            ),
                          ),
                      icon: _isContactingPassenger
                          ? SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colorScheme.primary,
                                semanticsLabel: 'Opening chat',
                              ),
                            )
                          : const AppIcon(AppIcons.messageCircle, size: 18),
                    ),
                ],
              ),
              if (_chatFeedbackMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                AppErrorBanner(
                  key: const ValueKey('driver-trip-chat-feedback'),
                  message: _chatFeedbackMessage!,
                  onRetry: _contactPassenger,
                  onDismiss: () => setState(() => _chatFeedbackMessage = null),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              hairline,
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  const Expanded(child: _SectionHeader(label: 'Route')),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExcludeSemantics(
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          statusLabel,
                          style: textStyles.labelSmall?.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              CompactRouteTimeline(pickup: fromName, dropoff: toName),
              for (final (label, value) in tripFacts(widget.trip))
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: textStyles.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          value,
                          textAlign: TextAlign.end,
                          style: textStyles.bodyMedium?.tabular.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_passengerRating != null || _passengerFeedback != null) ...[
                const SizedBox(height: AppSpacing.xl),
                hairline,
                const SizedBox(height: AppSpacing.xl),
                if (_passengerRating case final rating?)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Passenger rating',
                          style: textStyles.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Text(
                        rating.toStringAsFixed(1),
                        style: textStyles.titleSmall?.tabular.copyWith(
                          fontWeight: FontWeight.w500,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      ExcludeSemantics(
                        child: AppIcon(
                          AppIcons.starFilled,
                          size: 18,
                          color: context.semanticColors.rating,
                        ),
                      ),
                    ],
                  ),
                if (_passengerFeedback case final feedback?) ...[
                  if (_passengerRating != null)
                    const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.only(left: AppSpacing.md),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: colorScheme.outlineVariant,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      feedback,
                      style: textStyles.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: AppSpacing.xl),
              hairline,
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Fare details',
                style: textStyles.titleMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      isCanceled ? 'Quoted fare (not collected)' : 'Total fare',
                      style: textStyles.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    fare == null ? 'Unavailable' : formatPesoAmount(fare),
                    style: textStyles.headlineSmall?.tabular.copyWith(
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.4,
                      color: isCanceled
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              if (isCanceled) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Check Credits for any booking fee refund or cancellation '
                  'penalty.',
                  style: textStyles.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              hairline,
              if (widget.rideRepository case final repository?
                  when (isCompleted || isCanceled) && tripId.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: SafetyReportButton(
                    rideId: tripId,
                    rideRepository: repository,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

List<(String, String)> tripFacts(Map<String, dynamic> trip) {
  final facts = <(String, String)>[];
  final distance = trip['distance_km'];
  if (distance is num && distance.isFinite && distance > 0) {
    facts.add(('Distance', DistanceFormatter.fromKilometers(distance)));
  }
  final minutes = trip['duration_minutes'];
  if (minutes is num && minutes.isFinite && minutes > 0) {
    final rounded = minutes.round().clamp(1, 24 * 60);
    final hours = rounded ~/ 60;
    final rest = rounded % 60;
    facts.add((
      'Duration',
      hours == 0
          ? '$rest min'
          : rest == 0
          ? '$hours h'
          : '$hours h $rest min',
    ));
  }
  final status = (valueAsString(trip['status']) ?? '').toLowerCase();
  if (status == 'cancelled' || status == 'canceled') {
    final canceledBy = valueAsString(trip['cancelled_by']);
    final who = canceledBy == null || canceledBy.isEmpty
        ? null
        : canceledBy == valueAsString(trip['driver_id'])
        ? 'You'
        : canceledBy == valueAsString(trip['passenger_id'])
        ? 'Passenger'
        : 'Support';
    if (who != null) facts.add(('Canceled by', who));
    final reason = valueAsString(trip['cancellation_reason']);
    if (reason != null && reason.isNotEmpty) {
      facts.add(('Reason', sentenceCase(reason.replaceAll('_', ' '), reason)));
    }
    final responsibility = valueAsString(trip['cancellation_responsibility']);
    if (responsibility != null && responsibility.isNotEmpty) {
      facts.add(('Review status', _responsibilityLabel(responsibility)));
    }
    final details = valueAsString(trip['cancellation_details']);
    if (details != null && details.isNotEmpty) {
      facts.add(('Details', details));
    }
  }
  return facts;
}

String _responsibilityLabel(String raw) => switch (raw.trim().toLowerCase()) {
  'pending_review' => 'Under review',
  'driver_fault' => 'Driver fault',
  'passenger_fault' => 'Passenger fault',
  'no_fault' => 'No fault',
  'safety_related' => 'Safety related',
  'system_fault' => 'System fault',
  'admin_override' => 'Reviewed by support',
  final other => sentenceCase(other.replaceAll('_', ' '), other),
};

class const TripDetailLoader({
  super.key,
  required this.rideId,
  required this.historyRepository,
  required this.builder,
}) extends StatefulWidget {
  final String rideId;
  final RideHistoryRepository historyRepository;
  final Widget Function(Map<String, dynamic> trip) builder;

  @override
  State<TripDetailLoader> createState() => _TripDetailLoaderState();
}

class _TripDetailLoaderState extends State<TripDetailLoader> {
  Map<String, dynamic>? _trip;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    final result = await widget.historyRepository.fetchTrip(widget.rideId);
    if (!mounted) return;
    setState(() {
      switch (result) {
        case Ok(value: final trip):
          _trip = trip;
        case Err(:final failure):
          _error = ErrorHandler.getErrorMessage(failure);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_trip case final trip?) return widget.builder(trip);
    final error = _error;
    if (error == null) {
      return TripReceiptLayout(
        onBack: () => context.pop(),
        child: const _TripDetailSkeleton(),
      );
    }
    return AppSecondaryPage(
      title: 'Trip',
      onBack: () => context.pop(),
      child: Center(
        child: AppRetryErrorView(
          title: 'Couldn’t load trip',
          message: error,
          actionLabel: 'Try again',
          onRetry: () => unawaited(_load()),
        ),
      ),
    );
  }
}

class const _TripDetailSkeleton() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final hairline = Divider(
      height: 1,
      thickness: 1,
      color: context.colorScheme.outlineVariant.withValues(alpha: 0.7),
    );
    return Semantics(
      label: 'Loading trip details',
      child: ExcludeSemantics(
        child: Skeletonizer.zone(
          key: const ValueKey<String>('driver-trip-detail-loading-skeleton'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Bone.text(width: 120, fontSize: 12),
              const SizedBox(height: AppSpacing.md),
              hairline,
              const SizedBox(height: AppSpacing.xl),
              const Bone.text(width: 72, fontSize: 11),
              const SizedBox(height: AppSpacing.md),
              const Row(
                children: [
                  Bone.circle(size: 42),
                  SizedBox(width: 14),
                  Expanded(child: Bone.text(width: 140, fontSize: 16)),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              hairline,
              const SizedBox(height: AppSpacing.xl),
              const Row(
                children: [
                  Expanded(child: Bone.text(width: 52, fontSize: 11)),
                  Bone(
                    width: 84,
                    height: 24,
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadius.pill),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Bone.multiText(lines: 2, fontSize: 15),
              for (var index = 0; index < 3; index++) ...[
                const SizedBox(height: AppSpacing.md),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Bone.text(width: 88, fontSize: 14),
                    Bone.text(width: 64, fontSize: 14),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class const _SectionHeader({required this.label}) extends StatelessWidget {
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        label.toUpperCase(),
        style: context.textStyles.labelSmall?.copyWith(
          color: context.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}
