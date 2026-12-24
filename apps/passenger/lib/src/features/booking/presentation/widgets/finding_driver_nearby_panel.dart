import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/domain/entities/booking_offer.dart';
import 'package:passenger/src/features/booking/domain/entities/driver.dart';
import 'package:passenger/src/features/booking/presentation/bloc/nearby_drivers/nearby_drivers_cubit.dart';
import 'package:passenger/src/features/booking/presentation/widgets/finding_driver_sheet.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_avatar_button.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_photo.dart';

class FindingDriverNearbyPanel extends StatefulWidget {
  const FindingDriverNearbyPanel({
    super.key,
    required this.availability,
    required this.offers,
    required this.fare,
    this.passengerCount = 1,
    required this.onRetry,
    required this.onSelectDriver,
    this.isChoosingDriver = false,
    required this.onAcceptOfferPressed,
    this.onBackPressed,
    required this.onCancelPressed,
    this.acceptingOfferId,
    this.isCanceling = false,
    this.isSendingRequest = false,
    this.refreshError,
    this.notice,
    this.requestedDriver,
    this.onViewProfile,
  });

  final NearbyDriversState availability;
  final List<BookingOffer> offers;
  final double fare;
  final int passengerCount;
  final VoidCallback onRetry;
  final ValueChanged<Driver> onSelectDriver;
  final bool isChoosingDriver;
  final ValueChanged<BookingOffer> onAcceptOfferPressed;
  final VoidCallback? onBackPressed;
  final VoidCallback onCancelPressed;
  final String? acceptingOfferId;
  final bool isCanceling;
  final bool isSendingRequest;
  final String? refreshError;
  final String? notice;
  final Driver? requestedDriver;
  final void Function(Driver? driver, BookingOffer? offer)? onViewProfile;

  @override
  State<FindingDriverNearbyPanel> createState() =>
      _FindingDriverNearbyPanelState();
}

class _FindingDriverNearbyPanelState extends State<FindingDriverNearbyPanel> {
  String? _selectedDriverId;
  bool _requestSubmitted = false;

  @override
  void didUpdateWidget(covariant FindingDriverNearbyPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isChoosingDriver && widget.isChoosingDriver) {
      _selectedDriverId = null;
      _requestSubmitted = false;
    }
    if (!widget.isSendingRequest &&
        widget.isChoosingDriver &&
        widget.requestedDriver == null) {
      _requestSubmitted = false;
    }
    if (oldWidget.isSendingRequest &&
        !widget.isSendingRequest &&
        widget.isChoosingDriver) {
      _requestSubmitted = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final readyOffers = {
      for (final offer in widget.offers.where(
        (offer) => offer.status == 'pending',
      ))
        offer.driverId: offer,
    };
    final requestedDriver = widget.requestedDriver;
    final drivers = {
      for (final driver in widget.availability.drivers)
        if (widget.isChoosingDriver || readyOffers.containsKey(driver.id))
          driver.id: driver,
      if (!widget.isChoosingDriver && requestedDriver != null)
        requestedDriver.id: requestedDriver,
    };
    bool hasSeats(Driver? driver) =>
        !widget.isChoosingDriver ||
        (driver?.canSeat(widget.passengerCount) ?? true);
    final listedIds = {...readyOffers.keys, ...drivers.keys};
    final driverIds = [
      ...listedIds.where((id) => hasSeats(drivers[id])),
      ...listedIds.where((id) => !hasSeats(drivers[id])),
    ];
    final everyDriverIsFull =
        driverIds.isNotEmpty && !hasSeats(drivers[driverIds.first]);
    final candidate = drivers[_selectedDriverId];
    final selectedDriver = hasSeats(candidate) ? candidate : null;
    final busy =
        widget.isCanceling ||
        widget.isSendingRequest ||
        (widget.isChoosingDriver && _requestSubmitted) ||
        widget.acceptingOfferId != null;
    final error = widget.availability.errorMessage ?? widget.refreshError;
    final notice = widget.notice;
    final onBackPressed = widget.onBackPressed;

    final colors = context.colorScheme;
    final hairline = colors.outlineVariant.withValues(alpha: 0.7);
    final (title, subtitle) = switch (widget) {
      FindingDriverNearbyPanel(isChoosingDriver: true) => (
        'Nearby drivers',
        everyDriverIsFull
            ? 'No driver nearby has enough free seats yet.'
            : 'Select a driver to send your request.',
      ),
      FindingDriverNearbyPanel(isSendingRequest: true) => (
        'Sending request',
        null,
      ),
      _ when readyOffers.isNotEmpty => (
        'Driver accepted',
        'Confirm to start your ride.',
      ),
      _ => ('Waiting for driver', 'Your request was sent.'),
    };
    final errorMessage = widget.availability.hasLoaded
        ? 'Unable to refresh drivers.'
        : widget.isChoosingDriver
        ? 'Unable to load nearby drivers.'
        : 'Unable to load drivers. Your request is still active.';

    return FindingDriverSheet(
      key: const ValueKey('finding-driver-nearby-panel'),
      maxHeightFactor: 0.65,
      child: CustomScrollView(
        shrinkWrap: true,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppLayout.pagePadding,
              AppSpacing.xl,
              AppLayout.pagePadding,
              AppSpacing.md,
            ),
            sliver: SliverList.list(
              children: [
                if (notice != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      notice,
                      style: context.textStyles.bodyMedium?.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                FindingDriverSheetHeader(
                  title: Text(title),
                  subtitle: subtitle,
                  trailing: readyOffers.isNotEmpty
                      ? null
                      : Text(
                          formatPesoAmount(widget.fare),
                          style: context.textStyles.titleMedium?.tabular
                              .copyWith(color: colors.onSurface),
                        ),
                ),
                if (widget.isChoosingDriver &&
                    driverIds.isEmpty &&
                    error == null) ...[
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.onSurface,
                          key: const ValueKey('nearby-drivers-loading'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Looking for drivers',
                              style: context.textStyles.titleSmall?.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.availability.hasLoaded
                                  ? 'No drivers nearby yet.'
                                  : 'Drivers will appear here.',
                              style: context.textStyles.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          errorMessage,
                          key: const ValueKey('nearby-drivers-error'),
                          style: context.textStyles.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onRetry,
                        style: AppQuietInteraction.actionTextButtonStyle(
                          context,
                          foregroundColor: colors.onSurface,
                          expand: false,
                        ),
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (driverIds.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppLayout.pagePadding,
              ),
              sliver: SliverToBoxAdapter(
                child: Divider(height: 1, color: hairline),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppLayout.pagePadding - AppSpacing.sm,
            ),
            sliver: SliverList.separated(
              itemCount: driverIds.length,
              separatorBuilder: (_, _) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Divider(height: 1, color: hairline),
              ),
              itemBuilder: (context, index) {
                final id = driverIds[index];
                return _DriverRow(
                  onViewProfile: widget.onViewProfile,
                  key: ValueKey('nearby-driver-$id'),
                  driver: drivers[id],
                  offer: readyOffers[id],
                  isBusy: busy,
                  isAccepting:
                      widget.acceptingOfferId != null &&
                      widget.acceptingOfferId == readyOffers[id]?.offerId,
                  onChoose: widget.onAcceptOfferPressed,
                  onSelectDriver: widget.isChoosingDriver
                      ? (driver) =>
                            setState(() => _selectedDriverId = driver.id)
                      : null,
                  isSelected: id == selectedDriver?.id,
                  hasSeats: hasSeats(drivers[id]),
                );
              },
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppLayout.pagePadding,
              AppSpacing.md,
              AppLayout.pagePadding,
              AppSpacing.lg,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.isChoosingDriver && driverIds.isNotEmpty) ...[
                    FilledButton(
                      onPressed: busy || selectedDriver == null
                          ? null
                          : () {
                              setState(() => _requestSubmitted = true);
                              widget.onSelectDriver(selectedDriver);
                            },
                      style: AppQuietInteraction.filledButtonStyle(context),
                      child: Text(
                        _requestSubmitted
                            ? 'Sending request…'
                            : 'Request driver',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (onBackPressed != null)
                      _buildChoosingFooterActions(
                        context,
                        busy: busy,
                        onBack: onBackPressed,
                        onCancel: widget.onCancelPressed,
                        isCanceling: widget.isCanceling,
                      )
                    else
                      TextButton(
                        onPressed: busy ? null : widget.onCancelPressed,
                        style: AppQuietInteraction.actionTextButtonStyle(
                          context,
                        ),
                        child: const Text('Back to trip'),
                      ),
                  ] else if (widget.isChoosingDriver) ...[
                    FilledButton(
                      onPressed: busy
                          ? null
                          : (onBackPressed ?? widget.onCancelPressed),
                      style: AppQuietInteraction.filledButtonStyle(context),
                      child: const Text('Back to trip'),
                    ),
                    if (onBackPressed != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      TextButton(
                        key: const ValueKey('nearby-drivers-cancel-search'),
                        onPressed: busy ? null : widget.onCancelPressed,
                        style: AppQuietInteraction.actionTextButtonStyle(
                          context,
                          foregroundColor: colors.error,
                        ),
                        child: Text(
                          widget.isCanceling ? 'Cancelling…' : 'Cancel search',
                        ),
                      ),
                    ],
                  ] else
                    OutlinedButton(
                      onPressed: busy ? null : widget.onCancelPressed,
                      style: AppQuietInteraction.outlinedButtonStyle(
                        context,
                        foregroundColor: colors.error,
                      ),
                      child: Text(
                        widget.isCanceling ? 'Cancelling…' : 'Cancel request',
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChoosingFooterActions(
    BuildContext context, {
    required bool busy,
    required VoidCallback onBack,
    required VoidCallback onCancel,
    required bool isCanceling,
  }) {
    final colors = context.colorScheme;
    final cancelLabel = isCanceling ? 'Cancelling…' : 'Cancel search';
    return AppResponsiveActionRow(
      reverseInRow: false,
      spacing: AppSpacing.sm,
      stackedSpacing: AppSpacing.xs,
      primaryLabel: 'Back to trip',
      secondaryLabel: cancelLabel,
      primary: TextButton(
        onPressed: busy ? null : onBack,
        style: AppQuietInteraction.actionTextButtonStyle(context),
        child: const Text('Back to trip', textAlign: TextAlign.center),
      ),
      secondary: TextButton(
        key: const ValueKey('nearby-drivers-cancel-search'),
        onPressed: busy ? null : onCancel,
        style: AppQuietInteraction.actionTextButtonStyle(
          context,
          foregroundColor: colors.error,
        ),
        child: Text(cancelLabel, textAlign: TextAlign.center),
      ),
    );
  }
}

class const _DriverRow({
  super.key,
  this.driver,
  this.offer,
  required this.isBusy,
  required this.isAccepting,
  required this.onChoose,
  this.onSelectDriver,
  this.isSelected = false,
  this.hasSeats = true,
  this.onViewProfile,
}) extends StatelessWidget {
  final Driver? driver;
  final BookingOffer? offer;
  final bool isBusy;
  final bool isAccepting;
  final ValueChanged<BookingOffer> onChoose;
  final ValueChanged<Driver>? onSelectDriver;
  final bool isSelected;
  final bool hasSeats;
  final void Function(Driver? driver, BookingOffer? offer)? onViewProfile;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final resolvedDriver = driver;
    final resolvedOffer = offer;
    final selectCallback = onSelectDriver;
    final picture =
        AppVehiclePicture.of(resolvedOffer?.vehicleType, width: 44) ??
        AppVehiclePicture.of(resolvedDriver?.vehicleType, width: 44);
    final rating = resolvedOffer?.driverRating ?? resolvedDriver?.rating;
    final canSelect = selectCallback != null && resolvedDriver != null;
    final driverDisplayName =
        resolvedOffer?.displayDriverName ??
        resolvedDriver?.displayName ??
        'Driver';
    final vehicleSummary =
        resolvedOffer?.vehicleSummary ?? resolvedDriver?.vehicleSummary ?? '';
    final meta = [
      if (resolvedDriver != null) ...[
        '${resolvedDriver.etaMinutes.round()} min',
        DistanceFormatter.fromKilometers(resolvedDriver.distanceKm),
      ],
      if (rating != null && rating > 0) '${rating.toStringAsFixed(1)} rating',
    ].join(' · ');
    final secondaryStyle = context.textStyles.bodySmall?.tabular.copyWith(
      color: colors.onSurfaceVariant,
    );
    final seatsNote = hasSeats
        ? null
        : switch (resolvedDriver?.seatsLeft ?? 0) {
            0 => 'No seats left',
            1 => 'Only 1 seat left',
            final seats => 'Only $seats seats left',
          };

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            DriverAvatarButton(
              driverName: driverDisplayName,
              onPressed: onViewProfile == null
                  ? null
                  : () => onViewProfile?.call(driver, offer),
              child: DriverPhoto(
                driverId: offer?.driverId ?? driver?.id,
                size: 48,
                fallback: AppNetworkImage(
                  imageUrl: resolvedDriver?.avatarUrl,
                  width: 48,
                  height: 48,
                  borderRadius: BorderRadius.circular(24),
                  fallbackIcon: AppIcons.account,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    driverDisplayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.titleSmall?.copyWith(
                      color: hasSeats
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                    ),
                  ),
                  if (vehicleSummary.isNotEmpty)
                    Text(
                      vehicleSummary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: secondaryStyle,
                    ),
                  if (meta.isNotEmpty) Text(meta, style: secondaryStyle),
                  if (seatsNote != null)
                    Text(
                      seatsNote,
                      style: secondaryStyle?.copyWith(
                        color: colors.onSurface,
                        fontWeight: AppFontWeight.strong,
                      ),
                    ),
                ],
              ),
            ),
            if (picture != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Opacity(opacity: hasSeats ? 1 : 0.4, child: picture),
            ] else if (canSelect) ...[
              const SizedBox(width: AppSpacing.sm),
              ExcludeSemantics(
                child: AppIcon(
                  isSelected ? AppIcons.checkCircle : AppIcons.circleEmpty,
                  size: 22,
                  color: isSelected ? colors.primary : colors.outlineVariant,
                ),
              ),
            ],
          ],
        ),
        if (resolvedOffer case final BookingOffer readyOffer when !canSelect)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              children: [
                Text(
                  'Fare ${formatPesoAmount(readyOffer.proposedFare)}',
                  style: context.textStyles.titleSmall?.tabular.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                FilledButton(
                  onPressed: isBusy ? null : () => onChoose(readyOffer),
                  style: AppQuietInteraction.filledButtonStyle(context)
                      .copyWith(
                        minimumSize: const WidgetStatePropertyAll(
                          Size(96, AppSize.minimumTouchTarget),
                        ),
                      ),
                  child: Text(isAccepting ? 'Confirming…' : 'Confirm'),
                ),
              ],
            ),
          )
        else if (!canSelect)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Row(
              children: [
                if (!MediaQuery.disableAnimationsOf(context)) ...[
                  SizedBox.square(
                    dimension: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: Text('Waiting for a response', style: secondaryStyle),
                ),
              ],
            ),
          ),
      ],
    );
    if (!canSelect) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        child: details,
      );
    }
    final radius = BorderRadius.circular(AppRadius.md);
    return Semantics(
      button: true,
      selected: isSelected,
      enabled: !isBusy && hasSeats,
      label: seatsNote == null
          ? 'Select ${resolvedDriver.displayName}'
          : '${resolvedDriver.displayName} unavailable',
      child: Material(
        color: isSelected ? colors.surfaceContainerHighest : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: isSelected
              ? BorderSide(color: colors.primary, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: isBusy || !hasSeats
              ? null
              : () => selectCallback(resolvedDriver),
          borderRadius: radius,
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          overlayColor: AppQuietInteraction.focusOverlay(
            colors.primary,
            alpha: 0.08,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            child: details,
          ),
        ),
      ),
    );
  }
}
