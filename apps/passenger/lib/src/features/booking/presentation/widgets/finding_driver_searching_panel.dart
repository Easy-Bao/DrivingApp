import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/presentation/widgets/booking_button_styles.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_route_connector.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_sheet.dart';

class FindingDriverSearchingPanel extends StatelessWidget {
  const FindingDriverSearchingPanel({
    super.key,
    required this.message,
    required this.fare,
    this.baseFare,
    required this.destination,
    this.pickupAddress,
    this.tipAmount,
    this.distance,
    this.duration,
    this.requestCreated = false,
    this.animate = true,
    this.refreshError,
    this.onRetryPressed,
    required this.onCancelPressed,
    this.isCanceling = false,
  });

  final String message;
  final double fare;
  final double? baseFare;
  final Place destination;
  final String? pickupAddress;
  final int? tipAmount;
  final String? distance;
  final String? duration;
  final bool requestCreated;
  final bool animate;
  final String? refreshError;
  final VoidCallback? onRetryPressed;
  final VoidCallback onCancelPressed;
  final bool isCanceling;

  String get _pickupAddress {
    final address = pickupAddress?.trim() ?? '';
    return address.isEmpty ? 'Current location' : address;
  }

  String get _pickupTitle {
    final address = _pickupAddress;
    final commaIndex = address.indexOf(',');
    return commaIndex > 0 ? address.substring(0, commaIndex).trim() : address;
  }

  String get _destinationTitle {
    final name = destination.name.trim();
    return name.isNotEmpty ? name : destination.displayName;
  }

  String get _destinationAddress {
    final address = destination.fullAddress.trim();
    return address.isNotEmpty ? address : _destinationTitle;
  }

  String get _dropoffLabel {
    final parts = [
      'Drop off',
      for (final part in [distance, duration])
        if (part != null && part.trim().isNotEmpty) part.trim(),
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final hairline = colors.outlineVariant.withValues(alpha: 0.7);
    final tip = tipAmount ?? 0;
    final explicitBaseFare = baseFare;
    final resolvedBaseFare =
        explicitBaseFare ?? (tip > 0 && fare >= tip ? fare - tip : fare);
    final totalFare = explicitBaseFare != null && tipAmount != null
        ? explicitBaseFare + tip
        : fare;
    final visibleRefreshError = refreshError?.trim() ?? '';

    return FindingDriverSheet(
      key: const ValueKey<String>('finding-driver-searching-panel'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppLayout.pagePadding,
          AppSpacing.xl,
          AppLayout.pagePadding,
          AppLayout.pagePadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FindingDriverSheetHeader(
              title: _SearchingDriverTitle(animate: animate),
              subtitle: message,
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              key: const ValueKey<String>('finding-driver-location-card'),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Column(
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: RouteStopMarker(isPickup: true, size: 20),
                            ),
                            Expanded(
                              child: Center(
                                child: SizedBox(
                                  width: 2,
                                  height: double.infinity,
                                  child: FindingDriverRouteConnector(
                                    color: colors.outlineVariant,
                                  ),
                                ),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.only(bottom: 2),
                              child: RouteStopMarker(isPickup: false, size: 20),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _RouteStop(
                                label: 'Pick up',
                                title: _pickupTitle,
                                address: _pickupAddress,
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Divider(height: 1, color: hairline),
                              ),
                              _RouteStop(
                                label: _dropoffLabel,
                                title: _destinationTitle,
                                address: _destinationAddress,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1, color: hairline),
                  ),
                  _FareSummary(
                    baseFare: resolvedBaseFare,
                    tip: tip,
                    total: totalFare,
                  ),
                ],
              ),
            ),
            if (visibleRefreshError.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      visibleRefreshError,
                      style: context.textStyles.bodySmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ),
                  if (onRetryPressed != null)
                    TextButton(
                      onPressed: onRetryPressed,
                      style: bookingTextButtonStyle(
                        context,
                        foregroundColor: colors.onSurface,
                        expand: false,
                      ),
                      child: const Text('Retry'),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              key: const ValueKey<String>('cancel-booking-button'),
              onPressed: isCanceling ? null : onCancelPressed,
              style: bookingOutlinedButtonStyle(
                context,
                foregroundColor: colors.error,
              ),
              child: isCanceling
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.error,
                      ),
                    )
                  : Text(requestCreated ? 'Cancel request' : 'Cancel search'),
            ),
          ],
        ),
      ),
    );
  }
}

class const _RouteStop({
  required this.label,
  required this.title,
  required this.address,
}) extends StatelessWidget {
  final String label;
  final String title;
  final String address;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.textStyles.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textStyles.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        if (address != title) ...[
          const SizedBox(height: 2),
          Text(
            address,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }
}

class const _FareSummary({
  required this.baseFare,
  required this.tip,
  required this.total,
}) extends StatelessWidget {
  final double baseFare;
  final int tip;
  final double total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final captionStyle = context.textStyles.bodySmall?.tabular.copyWith(
      color: colors.onSurfaceVariant,
    );
    return Column(
      key: const ValueKey<String>('finding-driver-fare'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Total · Cash', style: captionStyle)),
            const SizedBox(width: AppSpacing.md),
            Text(
              formatPesoAmount(total),
              style: context.textStyles.titleMedium?.tabular.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
        if (tip > 0) ...[
          const SizedBox(height: 2),
          Text(
            'Fare ${formatPesoAmount(baseFare)} · '
            'Tip ${formatPesoAmount(tip.toDouble())}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: captionStyle,
          ),
        ],
      ],
    );
  }
}

class _SearchingDriverTitle extends StatefulWidget {
  const _SearchingDriverTitle({required this.animate});

  final bool animate;

  @override
  State<_SearchingDriverTitle> createState() => _SearchingDriverTitleState();
}

class _SearchingDriverTitleState extends State<_SearchingDriverTitle> {
  static const String _title = 'Finding a driver';
  static const Duration _dotInterval = Duration(milliseconds: 500);

  Timer? _dotTimer;
  int _dotCount = 3;

  void _syncTimer() {
    final shouldRun =
        widget.animate &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (shouldRun) {
      _dotTimer ??= Timer.periodic(_dotInterval, (_) {
        if (!mounted) return;
        setState(() => _dotCount = _dotCount <= 1 ? 3 : _dotCount - 1);
      });
      return;
    }
    _dotTimer?.cancel();
    _dotTimer = null;
    if (_dotCount != 3 && mounted) setState(() => _dotCount = 3);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant _SearchingDriverTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) _syncTimer();
  }

  @override
  void dispose() {
    _dotTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style;
    return Text.rich(
      TextSpan(
        text: _title,
        children: [
          TextSpan(text: '.' * _dotCount),
          // Hidden dots keep the title width fixed so the line never reflows.
          TextSpan(
            text: '.' * (3 - _dotCount),
            style: style.copyWith(color: Colors.transparent),
          ),
        ],
      ),
      semanticsLabel: _title,
    );
  }
}
