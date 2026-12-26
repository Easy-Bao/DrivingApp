import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

class const CreditBalanceSummary({
  super.key,
  required this.summary,
  required this.onTopUp,
}) extends StatelessWidget {
  final CreditSummary summary;
  final VoidCallback? onTopUp;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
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
        ? colorScheme.errorContainer
        : summary.isLow
        ? semantic.warningContainer
        : colorScheme.inversePrimary;
    final emphasizeCaption = !summary.canTakeBookings || summary.isLow;

    final (statusLabel, statusIcon, badgeBg, badgeFg) = !summary.canTakeBookings
        ? (
            'Top up required',
            AppIcons.alertCircle,
            colorScheme.errorContainer,
            colorScheme.onErrorContainer,
          )
        : summary.isLow
        ? (
            'Running low',
            AppIcons.alertTriangle,
            semantic.warningContainer,
            semantic.onWarningContainer,
          )
        : (
            'Ready for bookings',
            AppIcons.checkCircle,
            semantic.successContainer,
            semantic.onSuccessContainer,
          );

    return AppHeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: '${summary.balance} credits. $statusLabel. $caption',
            excludeSemantics: true,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(statusIcon, size: 16, color: badgeFg),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          statusLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyles.labelMedium?.copyWith(
                            color: badgeFg,
                            fontWeight: AppFontWeight.strong,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formattedBalance,
                    key: const ValueKey<String>('driver-credit-balance'),
                    style: textStyles.displayLarge?.tabular.copyWith(
                      fontSize: 48,
                      letterSpacing: -1.4,
                      color: isNegative
                          ? colorScheme.errorContainer
                          : colorScheme.onPrimary,
                    ),
                  ),
                ),
                Text(
                  'credits',
                  style: textStyles.bodyMedium?.copyWith(
                    color: colorScheme.inversePrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  caption,
                  textAlign: TextAlign.center,
                  style: textStyles.bodyMedium?.tabular.copyWith(
                    color: captionColor,
                    fontWeight: emphasizeCaption ? AppFontWeight.strong : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            key: const ValueKey<String>('driver-credits-top-up'),
            onPressed: onTopUp,
            style: _topUpStyle(context),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(AppIcons.plus, size: 16),
                SizedBox(width: AppSpacing.sm),
                Text('Top up'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  ButtonStyle _topUpStyle(BuildContext context) {
    final colors = context.colorScheme;
    return AppQuietInteraction.filledButtonStyle(context).copyWith(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? colors.onPrimary.withValues(alpha: 0.12)
            : colors.onPrimary,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? colors.onPrimary.withValues(alpha: 0.5)
            : colors.primary,
      ),
      overlayColor: AppQuietInteraction.focusOverlay(
        colors.primary,
        alpha: 0.16,
      ),
    );
  }
}

class const CreditSectionTitle(this.text, {super.key, this.trailing})
    extends StatelessWidget {
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return AppSectionHeader(
      text,
      trailing: trailing == null
          ? null
          : Text(
              trailing,
              style: context.textStyles.bodySmall?.tabular.copyWith(
                color: context.colorScheme.onSurfaceVariant,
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
    final semantic = context.semanticColors;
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
        ? semantic.success
        : isPenalty
        ? colorScheme.error
        : colorScheme.onSurface;
    final customAsset = switch (entry.kind) {
      CreditEntryKind.bookingFee => _CreditSvgAssets.booking,
      CreditEntryKind.welcome => _CreditSvgAssets.welcome,
      CreditEntryKind.topUp => _CreditSvgAssets.topUp,
      CreditEntryKind.cancellationPenalty => _CreditSvgAssets.cancellation,
      _ => null,
    };
    final (iconData, iconBg, iconFg) = isCredit
        ? (
            entry.kind == CreditEntryKind.topUp
                ? AppIcons.wallet
                : AppIcons.plus,
            semantic.successContainer,
            semantic.onSuccessContainer,
          )
        : isPenalty
        ? (
            AppIcons.alertTriangle,
            colorScheme.errorContainer,
            colorScheme.onErrorContainer,
          )
        : (
            AppIcons.route,
            colorScheme.surfaceContainerHighest,
            colorScheme.onSurface,
          );

    return Semantics(
      container: true,
      label:
          '${entry.kind.label}, $actionVerb '
          '${entry.amount.abs()} credits, $subtitle. '
          'Balance ${entry.balanceAfter}.',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIconTile(
              iconData,
              color: iconFg,
              backgroundColor: iconBg,
              picture: customAsset == null ? null : _CreditSvgIcon(customAsset),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.kind.label,
                    style: textStyles.bodyLarge?.copyWith(
                      fontWeight: AppFontWeight.strong,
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
                    fontWeight: AppFontWeight.strong,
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
    final semantic = context.semanticColors;
    final textStyles = context.textStyles;
    final localizations = MaterialLocalizations.of(context);

    final (statusIcon, badgeBg, badgeFg) = switch (topUp.status) {
      CreditTopUpStatus.pending => (
        AppIcons.clock,
        semantic.infoContainer,
        semantic.onInfoContainer,
      ),
      CreditTopUpStatus.approved => (
        AppIcons.checkCircle,
        semantic.successContainer,
        semantic.onSuccessContainer,
      ),
      CreditTopUpStatus.rejected => (
        AppIcons.alertCircle,
        colorScheme.errorContainer,
        colorScheme.onErrorContainer,
      ),
    };
    final date = localizations.formatMediumDate(topUp.createdAt.toLocal());
    final reason = topUp.status == CreditTopUpStatus.rejected
        ? topUp.rejectionReason
        : '';

    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIconTile(
                  statusIcon,
                  color: badgeFg,
                  backgroundColor: badgeBg,
                  picture: topUp.status == CreditTopUpStatus.approved
                      ? const _CreditSvgIcon(_CreditSvgAssets.success)
                      : null,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SelectableText(
                            topUp.reference,
                            style: textStyles.bodyLarge?.tabular.copyWith(
                              fontWeight: AppFontWeight.strong,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Text(
                              topUp.status.label,
                              style: textStyles.labelMedium?.copyWith(
                                fontWeight: AppFontWeight.strong,
                                color: badgeFg,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$date · ${topUp.amount} credits',
                        style: textStyles.bodySmall?.tabular.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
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
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (reason.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text(
                  reason,
                  style: textStyles.bodySmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

abstract final class _CreditSvgAssets {
  static const success = 'assets/credits/credits-success-icon.svg';
  static const booking = 'assets/credits/credits-booking-icon.svg';
  static const welcome = 'assets/credits/credits-welcome-icon.svg';
  static const topUp = 'assets/credits/credits-topup-icon.svg';
  static const cancellation = 'assets/credits/credits-cancellation-icon.svg';
}

class const _CreditSvgIcon(this.asset) extends StatelessWidget {
  static const _iconSize = 30.0;

  final String asset;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SvgPicture(
        _CachedCreditSvgLoader(asset),
        width: _iconSize,
        height: _iconSize,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        renderingStrategy: RenderingStrategy.raster,
      ),
    );
  }
}

class const _CachedCreditSvgLoader(super.asset) extends AssetBytesLoader {
  @override
  Future<ByteData> loadBytes(BuildContext? context) =>
      svg.cache.putIfAbsent(cacheKey(context), () => super.loadBytes(context));
}
