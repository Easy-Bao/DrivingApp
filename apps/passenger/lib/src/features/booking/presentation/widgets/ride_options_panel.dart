import 'package:design_system/design_system.dart';
import 'package:flutter/widget_previews.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/booking.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_fare_details.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_options_loading_view.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_options_sub_views.dart';

enum _RideOptionsView { summary, offer, tip, discount, note, fareDetails }

class RideOptionsPanel extends StatefulWidget {
  const RideOptionsPanel({
    super.key,
    required this.passengerName,
    required this.pickupLabel,
    required this.destinationName,
    required this.destinationAddress,
    required this.fareResult,
    required this.onBookPressed,
    required this.customFareController,
    required this.customFareError,
    required this.isLoadingFare,
    required this.fareError,
    required this.onRetryFare,
    required this.onCustomFareChanged,
    required this.notesController,
    required this.onNotesChanged,
    required this.selectedTipAmount,
    required this.onTipSelected,
    required this.selectedDiscount,
    required this.onDiscountSelected,
    required this.totalFare,
    this.paymentMethod = PaymentMethod.cash,
    this.isExpanded = false,
    this.requiresSignIn = false,
    this.isRefreshingFare = false,
    this.scrollController,
    this.onPageBackPressed,
  });

  final String passengerName;
  final String pickupLabel;
  final String destinationName;
  final String destinationAddress;
  final FareEstimate? fareResult;
  final VoidCallback onBookPressed;
  final TextEditingController customFareController;
  final String? customFareError;
  final bool isLoadingFare;
  final String? fareError;
  final VoidCallback? onRetryFare;
  final ValueChanged<String> onCustomFareChanged;
  final TextEditingController notesController;
  final ValueChanged<String> onNotesChanged;
  final int selectedTipAmount;
  final ValueChanged<int> onTipSelected;
  final FareDiscount selectedDiscount;
  final ValueChanged<FareDiscount> onDiscountSelected;
  final double totalFare;
  final PaymentMethod paymentMethod;
  final bool isExpanded;
  final bool requiresSignIn;
  final bool isRefreshingFare;
  final ScrollController? scrollController;
  final VoidCallback? onPageBackPressed;

  @override
  State<RideOptionsPanel> createState() => _RideOptionsPanelState();
}

class _RideOptionsPanelState extends State<RideOptionsPanel> {
  _RideOptionsView _currentView = _RideOptionsView.summary;
  String? _lastValidOfferText;

  FareEstimate? get _fareResult => widget.fareResult;

  @override
  void didUpdateWidget(covariant RideOptionsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final needsFare =
        _currentView == _RideOptionsView.offer ||
        _currentView == _RideOptionsView.discount ||
        _currentView == _RideOptionsView.fareDetails;
    if (needsFare && widget.fareResult == null) {
      _currentView = _RideOptionsView.summary;
    }
  }

  double? get _minimumFare => _fareResult?.totalFare;

  double? get _enteredFare =>
      double.tryParse(widget.customFareController.text.trim());

  bool get _hasValidFare {
    final minimumFare = _minimumFare;
    final enteredFare = _enteredFare;
    return minimumFare != null &&
        enteredFare != null &&
        enteredFare >= minimumFare &&
        widget.customFareError == null;
  }

  void _showView(_RideOptionsView view) {
    if (view == _RideOptionsView.offer) {
      _lastValidOfferText = _hasValidFare
          ? widget.customFareController.text.trim()
          : _minimumFare?.toStringAsFixed(2);
    }
    setState(() => _currentView = view);
  }

  void _backToSummary() {
    if (_currentView == _RideOptionsView.offer && !_hasValidFare) {
      final fallback =
          _lastValidOfferText ?? _minimumFare?.toStringAsFixed(2) ?? '';
      if (fallback.isNotEmpty) {
        widget.customFareController.text = fallback;
        widget.onCustomFareChanged(fallback);
      }
    }
    FocusScope.of(context).unfocus();
    setState(() => _currentView = _RideOptionsView.summary);
  }

  Widget _buildFareStatus() {
    final error = widget.fareError;
    if (AppNetworkStatusScope.isUnavailableOf(context)) {
      return const RideOptionsLoadingView(showPrimaryAction: false);
    }
    if (error == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(child: Text('Fare details are unavailable.')),
      );
    }
    return RideFareStatusCard(error: error, onRetryFare: widget.onRetryFare);
  }

  Widget _buildFareBlock(BuildContext context) {
    final colors = context.colorScheme;
    final mutedStyle = context.textStyles.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final openDetails = _hasValidFare
        ? () => _showView(_RideOptionsView.fareDetails)
        : null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total fare', style: mutedStyle),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatPesoAmount(widget.totalFare),
                  key: const ValueKey('total-fare-amount'),
                  style: context.textStyles.headlineLarge?.tabular.copyWith(
                    fontSize: 32,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                    letterSpacing: -0.8,
                    height: 1.15,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(widget.paymentMethod.payInstruction, style: mutedStyle),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Semantics(
          button: true,
          label: 'Fare details',
          onTap: openDetails,
          excludeSemantics: true,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: const ValueKey('fare-summary'),
              onTap: openDetails,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              enableFeedback: false,
              splashFactory: NoSplash.splashFactory,
              overlayColor: AppQuietInteraction.focusOverlay(
                colors.primary,
                alpha: 0.08,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSize.minimumTouchTarget,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.sm,
                      AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Details',
                          style: context.textStyles.labelLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(width: 2),
                        AppIcon(
                          AppIcons.chevronRight,
                          size: 16,
                          color: colors.onSurface,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionGrid({
    required bool hasCustomOffer,
    required double? enteredFare,
    required String note,
  }) {
    final hasTip = widget.selectedTipAmount > 0;
    final hasDiscount = widget.selectedDiscount.applies;
    const gap = SizedBox(width: AppSpacing.sm);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _RideOptionTile(
                triggerKey: const ValueKey('custom-offer-trigger'),
                label: 'Offer',
                value: hasCustomOffer && enteredFare != null
                    ? formatPesoAmount(enteredFare)
                    : 'Standard',
                isActive: hasCustomOffer,
                onTap: () => _showView(_RideOptionsView.offer),
              ),
            ),
            gap,
            Expanded(
              child: _RideOptionTile(
                triggerKey: const ValueKey('tip-trigger'),
                label: 'Tip',
                value: hasTip
                    ? formatPesoAmount(widget.selectedTipAmount.toDouble())
                    : 'None',
                isActive: hasTip,
                onTap: () => _showView(_RideOptionsView.tip),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _RideOptionTile(
                triggerKey: const ValueKey('fare-discount-trigger'),
                label: 'Discount',
                value: hasDiscount ? widget.selectedDiscount.label : 'None',
                isActive: hasDiscount,
                onTap: () => _showView(_RideOptionsView.discount),
              ),
            ),
            gap,
            Expanded(
              child: _RideOptionTile(
                triggerKey: const ValueKey('trip-note-trigger'),
                label: 'Note',
                value: note.isNotEmpty ? note : 'Add',
                isActive: note.isNotEmpty,
                onTap: () => _showView(_RideOptionsView.note),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryView(BuildContext context) {
    final colors = context.colorScheme;
    final fareResult = _fareResult;
    final enteredFare = _enteredFare;
    final minimumFare = _minimumFare;
    final hasCustomOffer =
        minimumFare != null && enteredFare != null && enteredFare > minimumFare;
    final note = widget.notesController.text.trim();
    final canBook =
        widget.requiresSignIn || (_hasValidFare && !widget.isRefreshingFare);

    return Column(
      key: const ValueKey(_RideOptionsView.summary),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RideSummaryTripCard(
          pickupLabel: widget.pickupLabel,
          destinationName: widget.destinationName,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (widget.requiresSignIn)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(
              'Sign in or create an account to see your route and fare, then book a ride.',
              style: context.textStyles.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          )
        else if (fareResult == null)
          _buildFareStatus()
        else ...[
          _buildFareBlock(context),
          const SizedBox(height: AppSpacing.lg),
          _buildOptionGrid(
            hasCustomOffer: hasCustomOffer,
            enteredFare: enteredFare,
            note: note,
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
        SizedBox(
          width: double.infinity,
          child: AppPressable(
            enabled: canBook,
            child: FilledButton(
              key: const ValueKey('book-directly-button'),
              onPressed: canBook ? widget.onBookPressed : null,
              style: AppQuietInteraction.filledButtonStyle(context),
              child: Text(
                widget.requiresSignIn
                    ? 'Sign in to book'
                    : fareResult == null
                    ? widget.isLoadingFare
                          ? 'Calculating fare…'
                          : 'Fare unavailable'
                    : widget.isRefreshingFare
                    ? 'Updating fare…'
                    : 'Book',
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCurrentView(BuildContext context) {
    switch (_currentView) {
      case _RideOptionsView.summary:
        return _buildSummaryView(context);
      case _RideOptionsView.offer:
        final minimumFare = _minimumFare;
        if (minimumFare == null) return const SizedBox.shrink();
        return RideOfferSubView(
          minimumFare: minimumFare,
          enteredFare: _enteredFare,
          hasValidFare: _hasValidFare,
          customFareController: widget.customFareController,
          customFareError: widget.customFareError,
          onCustomFareChanged: (value) {
            widget.onCustomFareChanged(value);
            setState(() {});
          },
          onBackToSummary: _backToSummary,
        );
      case _RideOptionsView.tip:
        return RideTipSubView(
          selectedTipAmount: widget.selectedTipAmount,
          onTipSelected: (amount) {
            widget.onTipSelected(amount);
            setState(() {});
          },
          onBackToSummary: _backToSummary,
        );
      case _RideOptionsView.discount:
        return RideDiscountSubView(
          selectedDiscount: widget.selectedDiscount,
          onDiscountSelected: (discount) {
            widget.onDiscountSelected(discount);
            setState(() {});
          },
          onBackToSummary: _backToSummary,
        );
      case _RideOptionsView.note:
        return RideNoteSubView(
          notesController: widget.notesController,
          onNotesChanged: (value) {
            widget.onNotesChanged(value);
            setState(() {});
          },
          onBackToSummary: _backToSummary,
        );
      case _RideOptionsView.fareDetails:
        final fareResult = _fareResult;
        if (fareResult == null) return const SizedBox.shrink();
        return RideFareDetails(
          passengerName: widget.passengerName,
          fareResult: fareResult,
          offeredFare: _enteredFare ?? fareResult.totalFare,
          tipAmount: widget.selectedTipAmount,
          discount: widget.selectedDiscount,
          totalFare: widget.totalFare,
          onBackPressed: _backToSummary,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoadingFare && !widget.requiresSignIn) {
      return const RideOptionsLoadingView(showPrimaryAction: true);
    }

    final reduceMotion = AppMotion.reduceMotion(context);
    final duration = AppMotion.resolveDuration(context, AppMotion.medium);
    final reverseDuration = AppMotion.resolveDuration(context, AppMotion.fast);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final maxScrollHeight =
        (screenHeight -
                MediaQuery.viewInsetsOf(context).bottom -
                MediaQuery.paddingOf(context).vertical -
                80)
            .clamp(0.0, screenHeight * 0.72);

    return PopScope(
      canPop: _currentView == _RideOptionsView.summary,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _backToSummary();
        }
      },
      child: Container(
        key: const ValueKey('ride-options-panel'),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: context.colorScheme.surfaceContainerLowest,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          border: Border(
            top: BorderSide(color: context.colorScheme.outlineVariant),
          ),
          boxShadow: [
            BoxShadow(
              color: context.colorScheme.onSurface.withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: context.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Flexible(
                  child: AnimatedSize(
                    duration: duration,
                    curve: AppMotion.easeOut,
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: duration,
                      reverseDuration: reverseDuration,
                      switchInCurve: AppMotion.easeOut,
                      switchOutCurve: AppMotion.easeOutReverse,
                      layoutBuilder: (currentChild, previousChildren) {
                        return Stack(
                          alignment: Alignment.topCenter,
                          clipBehavior: Clip.hardEdge,
                          children: [
                            for (final child in previousChildren)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: ExcludeSemantics(
                                    child: ClipRect(
                                      child: OverflowBox(
                                        alignment: Alignment.topCenter,
                                        minHeight: 0,
                                        maxHeight: double.infinity,
                                        child: child,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ?currentChild,
                          ],
                        );
                      },
                      transitionBuilder: (child, animation) {
                        final isSummary =
                            child.key ==
                            const ValueKey(_RideOptionsView.summary);
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: reduceMotion || isSummary
                                ? Offset.zero
                                : const Offset(0, 0.08),
                            end: Offset.zero,
                          ).animate(animation),
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        );
                      },
                      child: ConstrainedBox(
                        key: ValueKey(_currentView),
                        constraints: BoxConstraints(maxHeight: maxScrollHeight),
                        child: SingleChildScrollView(
                          controller: _currentView == _RideOptionsView.summary
                              ? widget.scrollController
                              : null,
                          physics: const ClampingScrollPhysics(),
                          child: _buildCurrentView(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _RideOptionTile({
  required this.triggerKey,
  required this.label,
  required this.value,
  required this.isActive,
  required this.onTap,
}) extends StatelessWidget {
  final Key triggerKey;
  final String label;
  final String value;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final radius = BorderRadius.circular(AppRadius.lg);
    return Semantics(
      button: true,
      selected: isActive,
      label: '$label, $value',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: triggerKey,
          onTap: onTap,
          borderRadius: radius,
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          overlayColor: AppQuietInteraction.focusOverlay(
            colors.primary,
            alpha: 0.08,
          ),
          child: AnimatedContainer(
            duration: AppMotion.resolveDuration(context, AppMotion.fast),
            curve: AppMotion.easeOut,
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isActive
                  ? colors.surfaceContainerLow
                  : colors.surfaceContainerLowest,
              borderRadius: radius,
              border: Border.all(
                color: isActive ? colors.onSurface : colors.outlineVariant,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.titleSmall?.tabular.copyWith(
                    color: isActive
                        ? colors.onSurface
                        : colors.onSurfaceVariant,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

@Preview(
  group: 'Trip selection',
  name: 'Interactive ride options panel',
  size: Size(390, 800),
)
Widget rideOptionsPanelPreview() => const _RideOptionsPanelPreviewHost();

class _RideOptionsPanelPreviewHost extends StatefulWidget {
  const _RideOptionsPanelPreviewHost();

  @override
  State<_RideOptionsPanelPreviewHost> createState() =>
      _RideOptionsPanelPreviewHostState();
}

class _RideOptionsPanelPreviewHostState
    extends State<_RideOptionsPanelPreviewHost> {
  static const _fareResult = FareEstimate(
    baseFare: 20,
    distanceCharge: 5,
    timeCharge: 3.17,
    surgeCharge: 0,
    totalFare: 28.17,
  );

  final TextEditingController _customFareController = TextEditingController(
    text: '28.17',
  );
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _customFareController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(
        body: RideOptionsPanel(
          passengerName: 'Avery Cruz',
          pickupLabel: 'Mountain View',
          destinationName: 'Near Bathroom',
          destinationAddress: 'Near Bathroom, 1600 Amphitheatre Pkwy, Mountain View, California 94043, United States',
          fareResult: _fareResult,
          customFareController: _customFareController,
          customFareError: null,
          isLoadingFare: false,
          fareError: null,
          onRetryFare: null,
          onCustomFareChanged: (_) {},
          notesController: _notesController,
          onNotesChanged: (_) {},
          selectedTipAmount: 0,
          onTipSelected: (_) {},
          selectedDiscount: FareDiscount.none,
          onDiscountSelected: (_) {},
          totalFare: _fareResult.totalFare,
          onBookPressed: () {},
        ),
      ),
    );
  }
}
