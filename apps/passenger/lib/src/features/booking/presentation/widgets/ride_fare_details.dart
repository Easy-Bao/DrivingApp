import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/booking.dart';
import 'package:passenger/src/features/booking/presentation/widgets/ride_panel_header.dart';

class RideFareDetails extends StatelessWidget {
  const RideFareDetails({
    super.key,
    required this.passengerName,
    required this.fareResult,
    required this.offeredFare,
    required this.tipAmount,
    this.discount = FareDiscount.none,
    required this.totalFare,
    required this.onBackPressed,
  });
  final String passengerName;
  final FareEstimate fareResult;
  final double offeredFare;
  final int tipAmount;
  final FareDiscount discount;
  final double totalFare;
  final VoidCallback onBackPressed;

  double get _customOfferAdjustment {
    final adjustment = offeredFare - fareResult.totalFare;
    return adjustment > 0 ? adjustment : 0;
  }

  double get _surgeMultiplier {
    final subtotal =
        fareResult.baseFare + fareResult.distanceCharge + fareResult.timeCharge;
    if (subtotal <= 0) return 1.0;
    return (subtotal + fareResult.surgeCharge) / subtotal;
  }

  String _currency(double amount) => formatPesoAmount(amount);

  String _perPassenger(String label) => fareResult.passengerCount > 1
      ? '$label × ${fareResult.passengerCount}'
      : label;

  Widget _amountRow(
    BuildContext context,
    String label,
    String value, {
    bool emphasize = false,
  }) {
    final colors = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: context.textStyles.bodyMedium?.copyWith(
                color: emphasize ? colors.onSurface : colors.onSurfaceVariant,
                fontWeight: emphasize
                    ? AppFontWeight.strong
                    : AppFontWeight.regular,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.bodyMedium?.tabular.copyWith(
                color: colors.onSurface,
                fontWeight: emphasize
                    ? AppFontWeight.strong
                    : AppFontWeight.regular,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> rows) {
    final colors = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: context.textStyles.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rows,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final hairline = Divider(
      height: AppSpacing.sm,
      color: colors.outlineVariant.withValues(alpha: 0.7),
    );
    final normalizedPassengerName = passengerName.trim();
    return Padding(
      key: const ValueKey('fare-details'),
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RidePanelHeader(
            title: 'Fare details',
            details: 'How your total is calculated',
            onClose: onBackPressed,
          ),
          const SizedBox(height: AppSpacing.xl),
          if (normalizedPassengerName.isNotEmpty) ...[
            _section(context, 'Passenger', [
              _amountRow(context, 'Name', normalizedPassengerName),
            ]),
            const SizedBox(height: AppSpacing.lg),
          ],
          _section(context, 'Fare', [
            _amountRow(
              context,
              _perPassenger('Base fare'),
              _currency(fareResult.baseFare),
            ),
            _amountRow(
              context,
              _perPassenger('Distance'),
              _currency(fareResult.distanceCharge),
            ),
            if (fareResult.timeCharge > 0)
              _amountRow(
                context,
                _perPassenger('Time'),
                _currency(fareResult.timeCharge),
              ),
            if (fareResult.airportSurcharge > 0)
              _amountRow(
                context,
                'Airport pickup',
                '+${_currency(fareResult.airportSurcharge)}',
              ),
            if (fareResult.fareDiscount > 0)
              _amountRow(
                context,
                discount.applies
                    ? '${discount.label} discount'
                    : 'Fare discount',
                '-${_currency(fareResult.fareDiscount)}',
              ),
            if (fareResult.surgeCharge > 0)
              _amountRow(
                context,
                'Dynamic surge (${_surgeMultiplier.toStringAsFixed(1)}x)',
                _currency(fareResult.surgeCharge),
              ),
            hairline,
            _amountRow(
              context,
              'Calculated fare',
              _currency(fareResult.totalFare),
              emphasize: true,
            ),
          ]),
          const SizedBox(height: AppSpacing.lg),
          _section(context, 'Extras', [
            if (_customOfferAdjustment > 0)
              _amountRow(
                context,
                'Custom offer adjustment',
                '+${_currency(_customOfferAdjustment)}',
              ),
            _amountRow(
              context,
              'Tip',
              tipAmount == 0 ? 'No tip added' : _currency(tipAmount.toDouble()),
            ),
          ]),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total fare',
                        style: context.textStyles.titleSmall?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pay your driver in cash',
                        style: context.textStyles.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  _currency(totalFare),
                  style: context.textStyles.headlineSmall?.tabular.copyWith(
                    color: colors.onSurface,
                    letterSpacing: -0.4,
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
