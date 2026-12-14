import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_discount.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_choice_tile.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_discount_selector.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_panel_header.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_tip_selector.dart';

const int rideNoteMaxLength = 160;

class RideOfferSubView extends StatelessWidget {
  const RideOfferSubView({
    super.key,
    required this.minimumFare,
    required this.enteredFare,
    required this.hasValidFare,
    required this.customFareController,
    required this.customFareError,
    required this.onCustomFareChanged,
    required this.onBackToSummary,
  });

  final double minimumFare;
  final double? enteredFare;
  final bool hasValidFare;
  final TextEditingController customFareController;
  final String? customFareError;
  final ValueChanged<String> onCustomFareChanged;
  final VoidCallback onBackToSummary;

  void _raiseBy(int increment) {
    final current = enteredFare ?? minimumFare;
    customFareController.text = (current + increment).toStringAsFixed(2);
    onCustomFareChanged(customFareController.text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RidePanelHeader(
          closeKey: const ValueKey('panel-back'),
          onClose: onBackToSummary,
          title: 'Your offer',
          details: 'Minimum ${formatPesoAmount(minimumFare)}',
        ),
        const SizedBox(height: AppSpacing.xl),
        TextField(
          key: const ValueKey('custom-offer-input'),
          controller: customFareController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          textInputAction: TextInputAction.done,
          onChanged: onCustomFareChanged,
          onSubmitted: (_) {
            if (hasValidFare) onBackToSummary();
          },
          style: context.textStyles.displaySmall?.tabular.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
            letterSpacing: -0.8,
          ),
          decoration: InputDecoration(
            prefixText: '₱ ',
            prefixStyle: context.textStyles.displaySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.onSurfaceVariant,
            ),
            hintText: '0.00',
            errorText: customFareError,
            errorMaxLines: 2,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.lg,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        RideChoiceGrid(
          columns: 3,
          children: [
            for (final increment in const [10, 20, 50])
              RideChoiceTile(
                label: '+₱$increment',
                tabular: true,
                onTap: () => _raiseBy(increment),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          key: const ValueKey('custom-offer-save'),
          onPressed: hasValidFare ? onBackToSummary : null,
          style: AppQuietInteraction.filledButtonStyle(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class RideTipSubView extends StatelessWidget {
  const RideTipSubView({
    super.key,
    required this.selectedTipAmount,
    required this.onTipSelected,
    required this.onBackToSummary,
  });

  final int selectedTipAmount;
  final ValueChanged<int> onTipSelected;
  final VoidCallback onBackToSummary;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RidePanelHeader(
          closeKey: const ValueKey('panel-back'),
          onClose: onBackToSummary,
          title: 'Tip your driver',
          details: 'Your driver gets the full tip.',
        ),
        const SizedBox(height: AppSpacing.xl),
        RideTipSelector(
          selectedTipAmount: selectedTipAmount,
          onTipSelected: onTipSelected,
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          key: const ValueKey('tip-save-button'),
          onPressed: onBackToSummary,
          style: AppQuietInteraction.filledButtonStyle(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class RideDiscountSubView extends StatelessWidget {
  const RideDiscountSubView({
    super.key,
    required this.selectedDiscount,
    required this.onDiscountSelected,
    required this.onBackToSummary,
  });

  final FareDiscount selectedDiscount;
  final ValueChanged<FareDiscount> onDiscountSelected;
  final VoidCallback onBackToSummary;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RidePanelHeader(
          closeKey: const ValueKey('panel-back'),
          onClose: onBackToSummary,
          title: 'Fare discount',
          details: 'Show a valid ID to your driver.',
        ),
        const SizedBox(height: AppSpacing.xl),
        RideDiscountSelector(
          selectedDiscount: selectedDiscount,
          onDiscountSelected: onDiscountSelected,
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          key: const ValueKey('discount-save-button'),
          onPressed: onBackToSummary,
          style: AppQuietInteraction.filledButtonStyle(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class RideNoteSubView extends StatelessWidget {
  const RideNoteSubView({
    super.key,
    required this.notesController,
    required this.onNotesChanged,
    required this.onBackToSummary,
  });

  static const List<String> presets = [
    'Wait at lobby',
    'Near entrance',
    'Have luggage',
    'Call on arrival',
  ];

  final TextEditingController notesController;
  final ValueChanged<String> onNotesChanged;
  final VoidCallback onBackToSummary;

  static final RegExp _sentenceBreak = RegExp(r'(?<=[.!?])\s+');
  static final RegExp _terminal = RegExp(r'[.!?]+$');

  static List<String> _sentences(String note) => [
    for (final sentence in note.trim().split(_sentenceBreak))
      if (sentence.trim().isNotEmpty) sentence.trim(),
  ];

  static bool _isPreset(String sentence, String preset) =>
      sentence.replaceFirst(_terminal, '').trim() == preset;

  static bool hasPreset(String note, String preset) =>
      _sentences(note).any((sentence) => _isPreset(sentence, preset));

  static String togglePreset(String note, String preset) {
    final current = note.trim();
    if (!hasPreset(current, preset)) {
      if (current.isEmpty) return preset;
      return _terminal.hasMatch(current)
          ? '$current $preset'
          : '$current. $preset';
    }
    final sentences = _sentences(current);
    final kept = [
      for (final sentence in sentences)
        if (!_isPreset(sentence, preset)) sentence,
    ];
    final last = sentences.last;
    if (kept.isNotEmpty &&
        _isPreset(last, preset) &&
        !_terminal.hasMatch(last) &&
        kept.last.endsWith('.')) {
      kept.last = kept.last.substring(0, kept.last.length - 1);
    }
    return kept.join(' ');
  }

  void _togglePreset(String preset) {
    final next = togglePreset(notesController.text, preset);
    notesController.text = next.length > rideNoteMaxLength
        ? next.substring(0, rideNoteMaxLength)
        : next;
    onNotesChanged(notesController.text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RidePanelHeader(
          closeKey: const ValueKey('panel-back'),
          onClose: onBackToSummary,
          title: 'Note for driver',
          details: 'Help your driver find you.',
        ),
        const SizedBox(height: AppSpacing.xl),
        TextField(
          key: const ValueKey('trip-note-input'),
          controller: notesController,
          minLines: 3,
          maxLines: 5,
          maxLength: rideNoteMaxLength,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.newline,
          onChanged: onNotesChanged,
          decoration: InputDecoration(
            hintText: 'Meet me at the side entrance',
            contentPadding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            counterStyle: context.textStyles.labelSmall?.tabular.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ListenableBuilder(
          listenable: notesController,
          builder: (context, _) {
            final note = notesController.text;
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final preset in presets)
                  RideChoiceTile(
                    label: preset,
                    pill: true,
                    selected: hasPreset(note, preset),
                    onTap: () => _togglePreset(preset),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          key: const ValueKey('trip-note-save'),
          onPressed: onBackToSummary,
          style: AppQuietInteraction.filledButtonStyle(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class RideSummaryTripCard extends StatelessWidget {
  const RideSummaryTripCard({
    super.key,
    required this.pickupLabel,
    required this.destinationName,
  });

  final String pickupLabel;
  final String destinationName;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Container(
      key: const ValueKey('trip-summary-card'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Column(
            children: [
              const RouteStopMarker(isPickup: true, size: 18),
              CustomPaint(
                size: const Size(2, 22),
                painter: _DottedLinePainter(color: colors.outlineVariant),
              ),
              const RouteStopMarker(isPickup: false, size: 18),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pick up',
                  style: context.textStyles.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  pickupLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Drop off',
                  style: context.textStyles.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  destinationName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RideFareStatusCard extends StatelessWidget {
  const RideFareStatusCard({
    super.key,
    required this.error,
    required this.onRetryFare,
  });

  final String error;
  final VoidCallback? onRetryFare;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.error.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(AppIcons.alertCircle, color: colors.error, size: 18),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  error,
                  style: context.textStyles.bodySmall?.copyWith(
                    color: colors.error,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          if (onRetryFare != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onRetryFare,
                style: AppQuietInteraction.textButtonStyle(
                  colors,
                  foregroundColor: colors.onSurface,
                ),
                child: const Text('Try again'),
              ),
            ),
        ],
      ),
    );
  }
}

class _DottedLinePainter extends CustomPainter {
  const _DottedLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    var startY = 3.0;
    while (startY < size.height - 3.0) {
      canvas.drawCircle(Offset(size.width / 2, startY), 1.0, paint);
      startY += 5.0;
    }
  }

  @override
  bool shouldRepaint(covariant _DottedLinePainter oldDelegate) =>
      color != oldDelegate.color;
}
