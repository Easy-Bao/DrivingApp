import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class const CreditBalanceSummary({super.key, required this.summary})
    extends StatelessWidget {
  final CreditSummary summary;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final isNegative = summary.balance < 0;
    final formattedBalance = isNegative
        ? '−${summary.balance.abs()}'
        : '${summary.balance}';
    final shortfall = summary.bookingFee - summary.balance;
    final caption = isNegative
        ? 'Balance is negative · Top up at least $shortfall credits to take bookings'
        : !summary.canTakeBookings
        ? 'Top up to take bookings'
        : summary.bookingsLeft == 1
        ? '${summary.bookingFee} credits per booking · 1 booking left'
        : '${summary.bookingFee} credits per booking · '
              '${summary.bookingsLeft} bookings left';
    final captionColor = !summary.canTakeBookings
        ? colorScheme.error
        : summary.isLow
        ? context.semanticColors.warning
        : colorScheme.onSurfaceVariant;
    final emphasizeCaption = !summary.canTakeBookings || summary.isLow;

    return Semantics(
      container: true,
      label: '${summary.balance} credits. $caption',
      excludeSemantics: true,
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formattedBalance,
              key: const ValueKey<String>('driver-credit-balance'),
              style: textStyles.displayLarge?.tabular.copyWith(
                fontSize: 44,
                fontWeight: FontWeight.w600,
                letterSpacing: -1.2,
                color: isNegative ? colorScheme.error : colorScheme.onSurface,
              ),
            ),
          ),
          Text(
            'credits',
            style: textStyles.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: textStyles.bodyMedium?.tabular.copyWith(
              color: captionColor,
              fontWeight: emphasizeCaption ? FontWeight.w500 : null,
            ),
          ),
        ],
      ),
    );
  }
}

class const CreditSectionTitle(this.text, {super.key}) extends StatelessWidget {
  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: context.textStyles.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: context.colorScheme.onSurface,
        ),
      ),
    );
  }
}

class const CreditEntryTile({super.key, required this.entry})
    extends StatelessWidget {
  final CreditEntry entry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final localizations = MaterialLocalizations.of(context);
    final createdAt = entry.createdAt.toLocal();
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(createdAt),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final subtitle = [
      '${localizations.formatMediumDate(createdAt)}, $time',
      if (entry.bookingReference.isNotEmpty) 'Trip ${entry.bookingReference}',
      if (entry.topUpReference.isNotEmpty) entry.topUpReference,
    ].join(' · ');
    final isCredit = entry.amount > 0;
    final isPenalty = entry.kind == CreditEntryKind.cancellationPenalty;
    final isRefund =
        entry.kind == CreditEntryKind.bookingFeeRefund ||
        entry.kind == CreditEntryKind.penaltyRefund;
    final amount = isCredit ? '+${entry.amount}' : '−${entry.amount.abs()}';
    final balanceAfter = entry.balanceAfter < 0
        ? '−${entry.balanceAfter.abs()}'
        : '${entry.balanceAfter}';
    final actionVerb = isRefund
        ? 'refunded'
        : isPenalty
        ? 'charged'
        : isCredit
        ? 'added'
        : 'used';
    final amountColor = isCredit
        ? context.semanticColors.success
        : isPenalty
        ? colorScheme.error
        : colorScheme.onSurface;

    return Semantics(
      container: true,
      label:
          '${entry.kind.label}, $actionVerb '
          '${entry.amount.abs()} credits, $subtitle. '
          'Balance ${entry.balanceAfter}.',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.kind.label,
                    style: textStyles.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: textStyles.bodySmall?.tabular.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amount,
                  style: textStyles.bodyLarge?.tabular.copyWith(
                    fontWeight: FontWeight.w600,
                    color: amountColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Balance $balanceAfter',
                  style: textStyles.bodySmall?.tabular.copyWith(
                    color: entry.balanceAfter < 0
                        ? colorScheme.error
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class const CreditTopUpTile({super.key, required this.topUp})
    extends StatelessWidget {
  final CreditTopUp topUp;

  Future<void> _copyReference(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: topUp.reference));
    if (!context.mounted) return;
    unawaited(HapticFeedback.selectionClick());
    AppSnackBar.show(context, 'Top up ID copied.');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final localizations = MaterialLocalizations.of(context);
    final statusColor = switch (topUp.status) {
      CreditTopUpStatus.pending => context.semanticColors.info,
      CreditTopUpStatus.approved => context.semanticColors.success,
      CreditTopUpStatus.rejected => colorScheme.error,
    };
    final date = localizations.formatMediumDate(topUp.createdAt.toLocal());
    final reason = topUp.status == CreditTopUpStatus.rejected
        ? topUp.rejectionReason
        : '';

    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      topUp.reference,
                      style: textStyles.bodyLarge?.tabular.copyWith(
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$date · ${topUp.amount} credits',
                      style: textStyles.bodySmall?.tabular.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (reason.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        reason,
                        style: textStyles.bodySmall?.copyWith(
                          color: colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    topUp.status.label,
                    style: textStyles.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
                IconButton(
                  key: ValueKey<String>(
                    'driver-top-up-copy-${topUp.reference}',
                  ),
                  tooltip: 'Copy top up ID ${topUp.reference}',
                  constraints: const BoxConstraints(
                    minWidth: AppSize.minimumTouchTarget,
                    minHeight: AppSize.minimumTouchTarget,
                  ),
                  onPressed: () => unawaited(_copyReference(context)),
                  icon: AppIcon(
                    AppIcons.copy,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
