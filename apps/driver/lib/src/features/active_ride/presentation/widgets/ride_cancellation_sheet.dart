import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

final class CancellationChoice {
  const CancellationChoice({required this.reason, this.details = ''});

  final String reason;
  final String details;
}

typedef CancellationSubmitCallback = Future<String?> Function(
  CancellationChoice choice,
);

class RideCancellationSheet extends StatefulWidget {
  const RideCancellationSheet({super.key, this.onSubmit});

  final CancellationSubmitCallback? onSubmit;

  static const Map<String, String> cancellationReasons = {
    'passenger_requested_cancellation': 'Passenger asked me to cancel',
    'passenger_unreachable': 'Passenger is unreachable',
    'pickup_inaccessible': 'Pickup location is inaccessible',
    'vehicle_problem': 'Vehicle problem',
    'medical_emergency': 'Medical emergency · No penalty',
    'road_blocked': 'Road is blocked',
    'unsafe_pickup_location': 'Pickup location feels unsafe · No penalty',
    'passenger_behavior_unsafe': 'Passenger behavior is unsafe · No penalty',
    'accident': 'Accident · No penalty',
    'unable_to_continue': 'Unable to continue',
    'other': 'Other (requires details)',
  };

  static const int cancellationPenalty = 10;
  static const int bookingFee = 5;

  static const Set<String> safetyReasons = {
    'medical_emergency',
    'unsafe_pickup_location',
    'passenger_behavior_unsafe',
    'accident',
  };

  static const Set<String> immediateFaultReasons = {'vehicle_problem'};

  static String creditNote(String? reason) {
    if (reason == null) {
      return 'Canceling costs $cancellationPenalty credits unless it is for '
          'your safety.';
    }
    if (safetyReasons.contains(reason)) {
      return 'No cancellation penalty for safety reasons. Your '
          '$bookingFee-credit booking fee is not refunded.';
    }
    if (immediateFaultReasons.contains(reason)) {
      return 'Canceling costs $cancellationPenalty credits, and your '
          '$bookingFee-credit booking fee is not refunded. Your balance may go '
          'below zero.';
    }
    return 'Canceling costs $cancellationPenalty credits now. They are '
        'returned if a review clears you. Your balance may go below zero.';
  }

  @override
  State<RideCancellationSheet> createState() => _RideCancellationSheetState();
}

class _RideCancellationSheetState extends State<RideCancellationSheet> {
  final TextEditingController _detailsController = TextEditingController();
  String? _selectedReason;
  String? _validationMessage;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || _selectedReason == null) return;
    final details = _selectedReason == 'other'
        ? _detailsController.text.trim()
        : '';
    if (_selectedReason == 'other' && details.isEmpty) {
      setState(() => _validationMessage = 'Add details when choosing Other.');
      return;
    }
    final choice = CancellationChoice(
      reason: _selectedReason!,
      details: details,
    );
    final onSubmit = widget.onSubmit;
    if (onSubmit == null) {
      Navigator.pop(context, choice);
      return;
    }
    setState(() {
      _isSubmitting = true;
      _validationMessage = null;
    });
    final error = await onSubmit(choice);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, choice);
      return;
    }
    setState(() {
      _isSubmitting = false;
      _validationMessage = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final semanticColors = context.semanticColors;
    final textStyles = context.textStyles;
    final isOther = _selectedReason == 'other';
    final isSafety =
        _selectedReason != null &&
        RideCancellationSheet.safetyReasons.contains(_selectedReason);
    final hasPenalty = _selectedReason != null && !isSafety;
    final noteBg = isSafety
        ? semanticColors.successContainer
        : hasPenalty
        ? semanticColors.warningContainer
        : colors.surfaceContainerLow;
    final noteBorder = isSafety
        ? semanticColors.success.withValues(alpha: 0.35)
        : hasPenalty
        ? semanticColors.warning.withValues(alpha: 0.35)
        : colors.outlineVariant.withValues(alpha: 0.75);
    final noteTextColor = isSafety
        ? semanticColors.onSuccessContainer
        : hasPenalty
        ? semanticColors.onWarningContainer
        : colors.onSurfaceVariant;
    final noteIcon = isSafety
        ? AppIcons.shield
        : hasPenalty
        ? AppIcons.alertCircle
        : null;
    final noteIconColor = isSafety
        ? semanticColors.success
        : semanticColors.warning;

    return PopScope(
      canPop: !_isSubmitting,
      child: AppBottomSheetContainer(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.sm + 2,
          AppSpacing.xl,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Cancel ride?',
                  style: textStyles.titleLarge?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Choose the reason that best describes what happened.',
                style: textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSelectField<String>.anchored(
                key: const ValueKey('driver-cancellation-reason-dropdown'),
                value: _selectedReason,
                menuTitle: 'Reason for cancellation',
                decoration: const InputDecoration(
                  labelText: 'Reason for cancellation',
                  hintText: 'Select a reason',
                ),
                options: [
                  for (final entry
                      in RideCancellationSheet.cancellationReasons.entries)
                    AppSelectOption<String>(
                      value: entry.key,
                      label: entry.value,
                    ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        if (value != 'other') _detailsController.clear();
                        setState(() {
                          _selectedReason = value;
                          _validationMessage = null;
                        });
                      },
              ),
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                container: true,
                child: AnimatedContainer(
                  duration: AppMotion.resolveDuration(context, AppMotion.fast),
                  curve: AppMotion.easeOut,
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: noteBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: noteBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (noteIcon != null) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: ExcludeSemantics(
                            child: AppIcon(
                              noteIcon,
                              size: 16,
                              color: noteIconColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      Expanded(
                        child: Text(
                          RideCancellationSheet.creditNote(_selectedReason),
                          key: const ValueKey(
                            'driver-cancellation-credit-note',
                          ),
                          style: textStyles.bodySmall?.copyWith(
                            color: noteTextColor,
                            fontWeight: FontWeight.w500,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedSize(
                duration: AppMotion.resolveDuration(context, AppMotion.fast),
                curve: AppMotion.easeOut,
                alignment: Alignment.topCenter,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isOther) ...[
                      const SizedBox(height: AppSpacing.md),
                      TextField(
                        key: const ValueKey('driver-cancellation-details'),
                        controller: _detailsController,
                        enabled: !_isSubmitting,
                        maxLength: 500,
                        maxLines: 3,
                        onChanged: (_) {
                          if (_validationMessage != null) {
                            setState(() => _validationMessage = null);
                          }
                        },
                        decoration: const InputDecoration(
                          labelText: 'What happened?',
                          hintText: 'Add enough detail for a later review.',
                        ),
                      ),
                    ],
                    if (_validationMessage != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _validationMessage!,
                          style: textStyles.bodySmall?.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.75),
                  ),
                ),
                child: Text.rich(
                  TextSpan(
                    text: 'If the passenger is absent, use ',
                    style: textStyles.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.45,
                    ),
                    children: [
                      TextSpan(
                        text: 'Passenger did not arrive',
                        style: textStyles.bodySmall?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: colors.onSurface,
                        ),
                      ),
                      const TextSpan(
                        text:
                            ' after the waiting timer finishes — no penalty '
                            'applies and your 5-credit booking fee is returned.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppResponsiveActionRow(
                primaryLabel: _isSubmitting ? 'Canceling…' : 'Cancel ride',
                secondaryLabel: 'Keep ride',
                labelStyle: textStyles.labelLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                secondary: OutlinedButton(
                  style: AppQuietInteraction.outlinedButtonStyle(context)
                      .copyWith(
                        backgroundColor: const WidgetStatePropertyAll(
                          Colors.transparent,
                        ),
                      ),
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pop(context),
                  child: const Text('Keep ride', textAlign: TextAlign.center),
                ),
                primary: FilledButton(
                  key: const ValueKey('confirm-driver-cancel-ride-button'),
                  style: AppQuietInteraction.filledButtonStyle(context)
                      .copyWith(
                        backgroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.disabled)
                              ? colors.surfaceContainerHighest
                              : colors.error,
                        ),
                        foregroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.disabled)
                              ? colors.onSurfaceVariant.withValues(alpha: 0.38)
                              : colors.onError,
                        ),
                        overlayColor: AppQuietInteraction.focusOverlay(
                          colors.onError,
                          alpha: 0.16,
                        ),
                      ),
                  onPressed: _selectedReason == null || _isSubmitting
                      ? null
                      : () => unawaited(_submit()),
                  child: Text(
                    _isSubmitting ? 'Canceling…' : 'Cancel ride',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<CancellationChoice?> showRideCancellationSheet(
  BuildContext context, {
  CancellationSubmitCallback? onSubmit,
}) {
  return showModalBottomSheet<CancellationChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    useSafeArea: true,
    elevation: 0,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: AnimationStyle(
      duration: AppMotion.resolveDuration(
        context,
        AppTransitions.modalDuration,
      ),
      reverseDuration: AppMotion.resolveDuration(
        context,
        AppTransitions.modalReverseDuration,
      ),
    ),
    builder: (_) => RideCancellationSheet(onSubmit: onSubmit),
  );
}
