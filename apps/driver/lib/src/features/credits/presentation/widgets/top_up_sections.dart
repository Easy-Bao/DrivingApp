import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_state.dart';
import 'package:flutter/services.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';

class const TopUpStepProgress({
  super.key,
  required this.currentStep,
  required this.hasValidAmount,
  required this.hasProof,
  required this.enabled,
  required this.onSelectStep,
}) extends StatelessWidget {
  final TopUpStep currentStep;
  final bool hasValidAmount;
  final bool hasProof;
  final bool enabled;
  final ValueChanged<TopUpStep> onSelectStep;

  bool _isDone(TopUpStep step) => switch (step) {
    TopUpStep.amount => currentStep.number > 1 && hasValidAmount,
    TopUpStep.payment => currentStep.number > 2,
    TopUpStep.proof => hasProof,
  };

  bool _canTap(TopUpStep step) => enabled && step.number < currentStep.number;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;

    return Container(
      key: const ValueKey<String>('driver-top-up-step-progress'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: colorScheme.outlineVariant)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact =
              constraints.maxWidth < 330 ||
              MediaQuery.textScalerOf(context).scale(14) > 15;
          int flexFor(TopUpStep step) =>
              !isCompact || step == currentStep ? 3 : 1;
          bool showsLabel(TopUpStep step) => !isCompact || step == currentStep;

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                flex: flexFor(TopUpStep.amount),
                child: _ProgressNode(
                  step: TopUpStep.amount,
                  showLabel: showsLabel(TopUpStep.amount),
                  isDone: _isDone(TopUpStep.amount),
                  isActive: currentStep == TopUpStep.amount,
                  onTap: _canTap(TopUpStep.amount)
                      ? () => onSelectStep(TopUpStep.amount)
                      : null,
                ),
              ),
              _ProgressConnector(isFilled: currentStep.number > 1),
              Flexible(
                flex: flexFor(TopUpStep.payment),
                child: _ProgressNode(
                  step: TopUpStep.payment,
                  showLabel: showsLabel(TopUpStep.payment),
                  isDone: _isDone(TopUpStep.payment),
                  isActive: currentStep == TopUpStep.payment,
                  onTap: _canTap(TopUpStep.payment)
                      ? () => onSelectStep(TopUpStep.payment)
                      : null,
                ),
              ),
              _ProgressConnector(isFilled: currentStep.number > 2),
              Flexible(
                flex: flexFor(TopUpStep.proof),
                child: _ProgressNode(
                  step: TopUpStep.proof,
                  showLabel: showsLabel(TopUpStep.proof),
                  isDone: _isDone(TopUpStep.proof),
                  isActive: currentStep == TopUpStep.proof,
                  onTap: _canTap(TopUpStep.proof)
                      ? () => onSelectStep(TopUpStep.proof)
                      : null,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class const _ProgressNode({
  required this.step,
  required this.showLabel,
  required this.isDone,
  required this.isActive,
  required this.onTap,
}) extends StatelessWidget {
  final TopUpStep step;
  final bool showLabel;
  final bool isDone;
  final bool isActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textStyles = context.textStyles;

    final badgeBg = isActive
        ? colorScheme.primary
        : isDone
        ? semantic.successContainer
        : colorScheme.surfaceContainerHigh;
    final badgeFg = isActive
        ? colorScheme.onPrimary
        : isDone
        ? semantic.onSuccessContainer
        : colorScheme.onSurfaceVariant;
    final statusWord = isActive
        ? 'current step'
        : isDone
        ? 'completed'
        : 'upcoming';

    return Semantics(
      button: onTap != null,
      selected: isActive,
      label: 'Step ${step.number} of 3: ${step.shortLabel}, $statusWord',
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey<String>('driver-top-up-step-${step.name}'),
        onTap: onTap == null
            ? null
            : () {
                unawaited(HapticFeedback.selectionClick());
                onTap!();
              },
        borderRadius: BorderRadius.circular(AppRadius.md),
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        overlayColor: AppQuietInteraction.focusOverlay(colorScheme.primary),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSize.minimumTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: AppMotion.resolveDuration(context, AppMotion.fast),
                  curve: AppMotion.easeOut,
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: isDone && !isActive
                      ? AppIcon(AppIcons.check, size: 13, color: badgeFg)
                      : Text(
                          '${step.number}',
                          style: textStyles.labelSmall?.tabular.copyWith(
                            color: badgeFg,
                            fontWeight: AppFontWeight.strong,
                          ),
                        ),
                ),
                if (showLabel) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      step.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyles.labelMedium?.copyWith(
                        color: isActive || isDone
                            ? colorScheme.onSurface
                            : colorScheme.onSurfaceVariant,
                        fontWeight: isActive
                            ? AppFontWeight.strong
                            : AppFontWeight.regular,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _ProgressConnector({required this.isFilled})
    extends StatelessWidget {
  final bool isFilled;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: AnimatedContainer(
          duration: AppMotion.resolveDuration(context, AppMotion.fast),
          curve: AppMotion.easeOut,
          height: 2,
          decoration: BoxDecoration(
            color: isFilled
                ? semantic.success.withValues(alpha: 0.5)
                : colorScheme.outlineVariant,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
      ),
    );
  }
}

class const TopUpStageHeading({
  super.key,
  required this.title,
  required this.subtitle,
}) extends StatelessWidget {
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    return Semantics(
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textStyles.titleLarge?.copyWith(
              letterSpacing: -0.3,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: textStyles.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class const TopUpAmountCard({
  super.key,
  required this.details,
  required this.amount,
  required this.isCustomAmount,
  required this.hasValidAmount,
  required this.amountErrorMessage,
  required this.enabled,
  required this.customAmountController,
  required this.onSelectPresetOrCustom,
  required this.onCustomAmountChanged,
}) extends StatelessWidget {
  final CreditPaymentDetails details;
  final int amount;
  final bool isCustomAmount;
  final bool hasValidAmount;
  final String? amountErrorMessage;
  final bool enabled;
  final TextEditingController customAmountController;
  final ValueChanged<int?> onSelectPresetOrCustom;
  final ValueChanged<String> onCustomAmountChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final selectedPreset = isCustomAmount ? null : amount;

    return AppSurfaceCard(
      color: colorScheme.surfaceContainerHighest,
      showBorder: false,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    hasValidAmount
                        ? formatPesoAmount(details.totalPriceFor(amount) / 100)
                        : '₱—',
                    style: textStyles.displaySmall?.tabular.copyWith(
                      letterSpacing: -0.8,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  hasValidAmount ? '$amount credits' : '— credits',
                  style: textStyles.labelMedium?.tabular.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: AppFontWeight.strong,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = MediaQuery.textScalerOf(context).scale(14) > 20
                  ? 2
                  : 3;
              final chipWidth =
                  (constraints.maxWidth - AppSpacing.sm * (columns - 1)) /
                  columns;
              return Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final preset in CreditTopUp.suggestedAmounts)
                    SizedBox(
                      width: chipWidth,
                      child: _AmountChip(
                        chipKey: ValueKey<String>(
                          'driver-top-up-amount-$preset',
                        ),
                        label: '$preset',
                        semanticsLabel: '$preset credits',
                        selected: selectedPreset == preset,
                        enabled: enabled,
                        onTap: () => onSelectPresetOrCustom(preset),
                      ),
                    ),
                  SizedBox(
                    width: chipWidth,
                    child: _AmountChip(
                      chipKey: const ValueKey<String>(
                        'driver-top-up-amount-other',
                      ),
                      label: 'Other',
                      semanticsLabel: 'Other custom amount',
                      selected: isCustomAmount,
                      enabled: enabled,
                      onTap: () => onSelectPresetOrCustom(null),
                    ),
                  ),
                ],
              );
            },
          ),
          AnimatedSize(
            duration: AppMotion.resolveDuration(context, AppMotion.fast),
            curve: AppMotion.easeOut,
            alignment: Alignment.topCenter,
            child: isCustomAmount
                ? Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: TextField(
                      key: const ValueKey<String>(
                        'driver-top-up-custom-amount',
                      ),
                      controller: customAmountController,
                      enabled: enabled,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 4,
                      textInputAction: TextInputAction.done,
                      onChanged: onCustomAmountChanged,
                      decoration: InputDecoration(
                        labelText: 'Custom credits',
                        hintText: '50 to 5,000',
                        suffixText: 'credits',
                        errorText: amountErrorMessage,
                        counterText: '',
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            hasValidAmount
                ? '${formatPesoAmount(details.basePriceFor(amount) / 100)} + '
                      '${formatPesoAmount(details.commissionFor(amount) / 100)} '
                      'commission (${details.commissionPercentLabel})'
                : 'Enter 50 to 5,000 credits.',
            key: const ValueKey<String>('driver-top-up-amount-note'),
            style: textStyles.bodySmall?.tabular.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class const TopUpHowItWorksCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    return AppSurfaceCard(
      color: colorScheme.surfaceContainerHighest,
      showBorder: false,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How it works',
            style: textStyles.labelLarge?.copyWith(
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _HowItWorksRow(
            icon: AppIcons.wallet,
            text: 'Choose from 50 to 5,000 credits.',
          ),
          const SizedBox(height: AppSpacing.sm),
          const _HowItWorksRow(
            icon: AppIcons.banknote,
            text: 'Transfer using the bank QR code or account details.',
          ),
          const SizedBox(height: AppSpacing.sm),
          const _HowItWorksRow(
            icon: AppIcons.checkCircle,
            text: 'Upload your receipt screenshot for admin confirmation.',
          ),
        ],
      ),
    );
  }
}

class const _HowItWorksRow({required this.icon, required this.text})
    extends StatelessWidget {
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: AppIcon(icon, size: 15, color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: textStyles.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class const _AmountChip({
  required this.chipKey,
  required this.label,
  required this.semanticsLabel,
  required this.selected,
  required this.enabled,
  required this.onTap,
}) extends StatelessWidget {
  final Key chipKey;
  final String label;
  final String semanticsLabel;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: semanticsLabel,
      excludeSemantics: true,
      child: InkWell(
        key: chipKey,
        onTap: enabled
            ? () {
                unawaited(HapticFeedback.selectionClick());
                onTap();
              }
            : null,
        borderRadius: BorderRadius.circular(AppRadius.md),
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        overlayColor: AppQuietInteraction.focusOverlay(colorScheme.primary),
        child: AnimatedContainer(
          duration: AppMotion.resolveDuration(context, AppMotion.fast),
          curve: AppMotion.easeOut,
          constraints: const BoxConstraints(
            minHeight: AppSize.minimumTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected
                ? colorScheme.primary
                : colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: textStyles.labelLarge?.tabular.copyWith(
              color: selected
                  ? colorScheme.onPrimary
                  : enabled
                  ? colorScheme.onSurface
                  : colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
              fontWeight: selected
                  ? AppFontWeight.strong
                  : AppFontWeight.regular,
            ),
          ),
        ),
      ),
    );
  }
}

class const TopUpAmountBanner({
  super.key,
  required this.amount,
  required this.totalPesos,
  this.bankName,
  required this.enabled,
  required this.onEditAmount,
}) extends StatelessWidget {
  final int amount;
  final double totalPesos;
  final String? bankName;
  final bool enabled;
  final VoidCallback onEditAmount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textStyles = context.textStyles;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: semantic.infoContainer,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          AppIconTile(
            AppIcons.banknote,
            color: semantic.onInfoContainer,
            backgroundColor: colorScheme.surfaceContainerLowest,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transfer exactly ${formatPesoAmount(totalPesos)}',
                  style: textStyles.labelLarge?.tabular.copyWith(
                    color: semantic.onInfoContainer,
                  ),
                ),
                Text(
                  bankName == null || bankName!.isEmpty
                      ? '$amount credits'
                      : '$amount credits · $bankName',
                  style: textStyles.bodySmall?.tabular.copyWith(
                    color: semantic.onInfoContainer.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            key: const ValueKey<String>('driver-top-up-edit-amount'),
            style: AppQuietInteraction.textButtonStyle(
              colorScheme,
              foregroundColor: semantic.onInfoContainer,
            ),
            onPressed: enabled ? onEditAmount : null,
            child: const Text('Edit'),
          ),
        ],
      ),
    );
  }
}

class const TopUpPaymentCard({
  super.key,
  required this.details,
  required this.qrCode,
  required this.isLoadingQrCode,
  required this.qrCodeErrorMessage,
  required this.onRetryQrCode,
}) extends StatelessWidget {
  final CreditPaymentDetails details;
  final Uint8List? qrCode;
  final bool isLoadingQrCode;
  final String? qrCodeErrorMessage;
  final VoidCallback onRetryQrCode;

  @override
  Widget build(BuildContext context) {
    final qrCode = this.qrCode;
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    return AppSurfaceCard(
      color: colorScheme.surfaceContainerHighest,
      showBorder: false,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (qrCode != null) ...[
            Center(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Image.memory(
                  qrCode,
                  key: const ValueKey<String>('driver-top-up-qr'),
                  width: 204,
                  height: 204,
                  fit: BoxFit.contain,
                  semanticLabel: 'Payment QR code',
                  gaplessPlayback: true,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Scan with your banking or e-wallet app',
              textAlign: TextAlign.center,
              style: textStyles.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ] else if (isLoadingQrCode)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: Center(
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    semanticsLabel: 'Loading payment QR code',
                  ),
                ),
              ),
            )
          else if (qrCodeErrorMessage case final error?)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Column(
                children: [
                  AppIcon(
                    AppIcons.imageOff,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    error,
                    key: const ValueKey<String>('driver-top-up-qr-error'),
                    textAlign: TextAlign.center,
                    style: textStyles.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextButton.icon(
                    key: const ValueKey<String>('driver-top-up-qr-retry'),
                    style: AppQuietInteraction.textButtonStyle(colorScheme),
                    onPressed: onRetryQrCode,
                    icon: AppIcon(
                      AppIcons.refresh,
                      size: 15,
                      color: colorScheme.onSurface,
                    ),
                    label: const Text('Retry QR code'),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Divider(
                    height: 1,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.75),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: Text(
                    'Bank details',
                    style: textStyles.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(
                  child: Divider(
                    height: 1,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          _PaymentDetailRow(label: 'Bank', value: details.bankName),
          const SizedBox(height: AppSpacing.sm),
          _PaymentDetailRow(label: 'Account name', value: details.accountName),
          const SizedBox(height: AppSpacing.xs),
          TripReference(
            id: details.accountNumber,
            label: 'Account number',
            expanded: true,
          ),
        ],
      ),
    );
  }
}

class const TopUpReceiptTipBanner({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: AppIcon(
              AppIcons.info,
              size: 16,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Save a screenshot of your transfer receipt before continuing so you can upload it on the next step.',
              style: textStyles.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _PaymentDetailRow({required this.label, required this.value})
    extends StatelessWidget {
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textStyles = context.textStyles;
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: textStyles.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textStyles.bodyMedium?.copyWith(
                fontWeight: AppFontWeight.strong,
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const TopUpProofCard({
  super.key,
  required this.proof,
  required this.enabled,
  required this.referenceController,
  required this.onChoose,
  required this.onRemove,
}) extends StatelessWidget {
  final Uint8List? proof;
  final bool enabled;
  final TextEditingController referenceController;
  final VoidCallback onChoose;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final proof = this.proof;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textStyles = context.textStyles;

    return AppSurfaceCard(
      color: colorScheme.surfaceContainerHighest,
      showBorder: false,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (proof == null)
            Semantics(
              button: true,
              enabled: enabled,
              label: 'Add payment screenshot. JPEG or PNG, up to 5 MB.',
              excludeSemantics: true,
              child: InkWell(
                key: const ValueKey<String>('driver-top-up-add-proof'),
                onTap: enabled ? onChoose : null,
                borderRadius: BorderRadius.circular(AppRadius.md),
                enableFeedback: false,
                splashFactory: NoSplash.splashFactory,
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                hoverColor: Colors.transparent,
                overlayColor: AppQuietInteraction.focusOverlay(
                  colorScheme.primary,
                ),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 156),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.lg,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppIconTile(AppIcons.image, size: 56),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Add payment screenshot',
                        style: textStyles.titleSmall?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'JPEG or PNG · Max 5 MB · Keep amount and reference visible',
                        textAlign: TextAlign.center,
                        style: textStyles.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: semantic.successContainer,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(
                          AppIcons.checkCircle,
                          size: 14,
                          color: semantic.onSuccessContainer,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            'Screenshot attached',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyles.labelSmall?.copyWith(
                              color: semantic.onSuccessContainer,
                              fontWeight: AppFontWeight.strong,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              height: 212,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.memory(
                proof,
                key: const ValueKey<String>('driver-top-up-proof'),
                fit: BoxFit.contain,
                semanticLabel: 'Payment screenshot',
                gaplessPlayback: true,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                TextButton.icon(
                  style: AppQuietInteraction.textButtonStyle(colorScheme),
                  onPressed: enabled ? onChoose : null,
                  icon: AppIcon(
                    AppIcons.image,
                    size: 15,
                    color: colorScheme.onSurface,
                  ),
                  label: const Text('Change'),
                ),
                TextButton.icon(
                  style: AppQuietInteraction.textButtonStyle(colorScheme)
                      .copyWith(
                        foregroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.disabled)
                              ? colorScheme.onSurface.withValues(alpha: 0.38)
                              : colorScheme.error,
                        ),
                      ),
                  onPressed: enabled ? onRemove : null,
                  icon: AppIcon(
                    AppIcons.trash,
                    size: 15,
                    color: enabled
                        ? colorScheme.error
                        : colorScheme.onSurface.withValues(alpha: 0.38),
                  ),
                  label: const Text('Remove'),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          TextField(
            key: const ValueKey<String>('driver-top-up-reference'),
            controller: referenceController,
            enabled: enabled,
            maxLength: 64,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Reference number (optional)',
              hintText: 'e.g. InstaPay or bank transfer ref',
              helperText: 'Helps our team confirm your payment faster.',
              counterText: '',
            ),
          ),
        ],
      ),
    );
  }
}

class const TopUpCompletionSummaryCard({super.key, required this.topUp})
    extends StatelessWidget {
  final CreditTopUp topUp;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textStyles = context.textStyles;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TripReference(
            id: topUp.reference,
            label: 'Top up ID',
            expanded: true,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Divider(
              height: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          _PaymentDetailRow(
            label: 'Amount',
            value:
                '${formatPesoAmount(topUp.priceCentavos / 100)} · ${topUp.amount} credits',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Divider(
              height: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Status',
                  style: textStyles.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: semantic.infoContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  topUp.status.label,
                  style: textStyles.labelSmall?.copyWith(
                    color: semantic.onInfoContainer,
                    fontWeight: AppFontWeight.strong,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
