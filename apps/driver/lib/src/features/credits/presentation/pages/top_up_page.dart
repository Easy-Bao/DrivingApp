import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_cubit.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_state.dart';
import 'package:driver/src/features/credits/presentation/widgets/top_up_sections.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class _OversizedProofException implements Exception {
  const _OversizedProofException();
}

class const TopUpPage({super.key, this.pickProof, this.onClose})
    extends StatefulWidget {
  final Future<Uint8List?> Function()? pickProof;
  final ValueChanged<bool>? onClose;

  @override
  State<TopUpPage> createState() => _TopUpPageState();
}

class _TopUpPageState extends State<TopUpPage> {
  final _customAmount = TextEditingController();
  final _payerReference = TextEditingController();
  bool _isPicking = false;
  int _lastStepNumber = TopUpStep.amount.number;
  bool _movingForward = true;

  @override
  void dispose() {
    _customAmount.dispose();
    _payerReference.dispose();
    super.dispose();
  }

  void _close(bool submitted) {
    final onClose = widget.onClose;
    if (onClose != null) {
      onClose(submitted);
      return;
    }
    context.pop(submitted);
  }

  void _handleBack(TopUpState state, TopUpCubit cubit) {
    if (state.isSubmitting) return;
    if (state.created != null) {
      _close(true);
      return;
    }
    if (cubit.previousStep()) return;
    _close(false);
  }

  void _selectPresetOrCustom(TopUpCubit cubit, int? value) {
    if (value != null) {
      cubit.selectAmount(value);
      return;
    }
    if (_customAmount.text.trim().isEmpty) {
      _customAmount.text = '${cubit.state.amount}';
    }
    cubit.enableCustomAmount();
  }

  Future<void> _chooseProof() async {
    if (_isPicking) return;
    _isPicking = true;
    try {
      final bytes = await (widget.pickProof ?? _pickFromGallery)();
      if (!mounted || bytes == null) return;
      BlocProvider.of<TopUpCubit>(context).attachProof(bytes);
    } on _OversizedProofException {
      if (!mounted) return;
      BlocProvider.of<TopUpCubit>(context).reportProofError(
        'This screenshot is larger than 5 MB. Choose a smaller one.',
      );
    } catch (error) {
      developer.log('Unable to load the payment screenshot.', error: error);
      if (!mounted) return;
      BlocProvider.of<TopUpCubit>(context).reportProofError(
        'Unable to load that screenshot. Choose a JPEG or PNG image.',
      );
    } finally {
      _isPicking = false;
    }
  }

  Future<Uint8List?> _pickFromGallery() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2000,
      imageQuality: 85,
      requestFullMetadata: false,
    );
    if (picked == null) return null;
    try {
      if (await picked.length() > TopUpCubit.maxProofBytes) {
        throw const _OversizedProofException();
      }
      return await picked.readAsBytes();
    } finally {
      if ((Platform.isAndroid || Platform.isIOS) && picked.path.isNotEmpty) {
        final file = File(picked.path);
        if (file.isAbsolute) {
          try {
            await file.delete();
          } on FileSystemException catch (error) {
            developer.log('Unable to delete the picked copy.', error: error);
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TopUpCubit, TopUpState>(
      listenWhen: (previous, current) =>
          (previous.created == null && current.created != null) ||
          previous.step != current.step,
      listener: (_, state) {
        if (state.created != null) {
          unawaited(HapticFeedback.mediumImpact());
        }
        if (state.step.number != _lastStepNumber) {
          _movingForward = state.step.number > _lastStepNumber;
          _lastStepNumber = state.step.number;
        }
      },
      child: BlocBuilder<TopUpCubit, TopUpState>(
        builder: (context, state) {
          final cubit = BlocProvider.of<TopUpCubit>(context);
          final showStepSubtitle =
              state.created == null && state.details != null;
          return PopScope<Object?>(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              _handleBack(state, cubit);
            },
            child: AppSecondaryPage(
              title: 'Top up',
              subtitle: showStepSubtitle
                  ? 'Step ${state.step.number} of 3 · ${state.step.shortLabel}'
                  : null,
              onBack: () => _handleBack(state, cubit),
              maxWidth: AppLayout.pageMaxWidth,
              child: _buildBody(context, state, cubit),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, TopUpState state, TopUpCubit cubit) {
    final created = state.created;
    if (created != null) {
      return Center(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: AppCompletionView(
            title: 'Top up sent',
            message:
                '${created.amount} credits will be added once your payment is confirmed.',
            summary: TopUpCompletionSummaryCard(topUp: created),
            footnote:
                'We will notify you as soon as your top up has been reviewed.',
            primaryActionLabel: 'Done',
            onPrimaryAction: () => _close(true),
          ),
        ),
      );
    }

    final details = state.details;
    if (details == null) {
      if (state.loadErrorMessage case final message?) {
        return AppRetryErrorView(
          illustration: AppIllustration.offline,
          title: 'Top ups are unavailable',
          message: message,
          onRetry: () => unawaited(cubit.load()),
        );
      }
      return _buildLoadingSkeleton(context);
    }

    final transitionDuration = AppMotion.resolveDuration(
      context,
      AppMotion.medium,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth < 360
            ? AppLayout.pagePadding
            : AppLayout.pagePaddingWide;
        return Column(
          children: [
            TopUpStepProgress(
              currentStep: state.step,
              hasValidAmount: state.hasValidAmount,
              hasProof: state.proof != null,
              enabled: !state.isSubmitting,
              onSelectStep: cubit.goToStep,
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: transitionDuration,
                switchInCurve: AppMotion.easeOut,
                switchOutCurve: AppMotion.easeOutReverse,
                transitionBuilder: (child, animation) {
                  if (transitionDuration == Duration.zero) return child;
                  final slideOffset = _movingForward
                      ? const Offset(0.06, 0)
                      : const Offset(-0.06, 0);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: slideOffset,
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: _buildStageContent(
                  state: state,
                  details: details,
                  cubit: cubit,
                  horizontalPadding: horizontalPadding,
                ),
              ),
            ),
            _TopUpStageActionBar(
              horizontalPadding: horizontalPadding,
              state: state,
              onNext: cubit.nextStep,
              onSubmit: () =>
                  unawaited(cubit.submit(payerReference: _payerReference.text)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStageContent({
    required TopUpState state,
    required CreditPaymentDetails details,
    required TopUpCubit cubit,
    required double horizontalPadding,
  }) {
    final padding = EdgeInsets.fromLTRB(
      horizontalPadding,
      AppSpacing.lg,
      horizontalPadding,
      AppSpacing.xxl,
    );

    return switch (state.step) {
      TopUpStep.amount => SingleChildScrollView(
        key: const ValueKey<String>('driver-top-up-stage-amount'),
        physics: const ClampingScrollPhysics(),
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TopUpStageHeading(
              title: 'How many credits do you need?',
              subtitle: 'Credits pay for your bookings.',
            ),
            const SizedBox(height: AppSpacing.lg),
            TopUpAmountCard(
              details: details,
              amount: state.amount,
              isCustomAmount: state.isCustomAmount,
              hasValidAmount: state.hasValidAmount,
              amountErrorMessage: state.amountErrorMessage,
              enabled: !state.isSubmitting,
              customAmountController: _customAmount,
              onSelectPresetOrCustom: (value) =>
                  _selectPresetOrCustom(cubit, value),
              onCustomAmountChanged: cubit.setCustomAmount,
            ),
            const SizedBox(height: AppSpacing.lg),
            const TopUpHowItWorksCard(),
          ],
        ),
      ),
      TopUpStep.payment => SingleChildScrollView(
        key: const ValueKey<String>('driver-top-up-stage-payment'),
        physics: const ClampingScrollPhysics(),
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TopUpStageHeading(
              title: 'Pay with your bank app',
              subtitle: 'Scan the QR code or transfer manually to the bank account below.',
            ),
            const SizedBox(height: AppSpacing.lg),
            TopUpAmountBanner(
              amount: state.amount,
              totalPesos: state.totalPesos,
              enabled: !state.isSubmitting,
              onEditAmount: () => cubit.goToStep(TopUpStep.amount),
            ),
            const SizedBox(height: AppSpacing.md),
            TopUpPaymentCard(
              details: details,
              qrCode: state.qrCode,
              isLoadingQrCode: state.isLoadingQrCode,
              qrCodeErrorMessage: state.qrCodeErrorMessage,
              onRetryQrCode: () => unawaited(cubit.retryQrCode()),
            ),
            const SizedBox(height: AppSpacing.md),
            const TopUpReceiptTipBanner(),
          ],
        ),
      ),
      TopUpStep.proof => SingleChildScrollView(
        key: const ValueKey<String>('driver-top-up-stage-proof'),
        physics: const ClampingScrollPhysics(),
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TopUpStageHeading(
              title: 'Upload proof of payment',
              subtitle: 'Attach your transfer screenshot so we can confirm and add your credits.',
            ),
            const SizedBox(height: AppSpacing.lg),
            TopUpAmountBanner(
              amount: state.amount,
              totalPesos: state.totalPesos,
              bankName: details.bankName,
              enabled: !state.isSubmitting,
              onEditAmount: () => cubit.goToStep(TopUpStep.amount),
            ),
            const SizedBox(height: AppSpacing.md),
            TopUpProofCard(
              proof: state.proof,
              enabled: !state.isSubmitting,
              referenceController: _payerReference,
              onChoose: () => unawaited(_chooseProof()),
              onRemove: cubit.removeProof,
            ),
          ],
        ),
      ),
    };
  }

  Widget _buildLoadingSkeleton(BuildContext context) {
    return Semantics(
      label: 'Loading payment details',
      child: ExcludeSemantics(
        child: Skeletonizer(
          key: const ValueKey<String>('driver-top-up-loading-skeleton'),
          child: Column(
            children: [
              TopUpStepProgress(
                currentStep: TopUpStep.amount,
                hasValidAmount: true,
                hasProof: false,
                enabled: false,
                onSelectStep: (_) {},
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppLayout.pagePadding,
                    AppSpacing.lg,
                    AppLayout.pagePadding,
                    AppSpacing.xxl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const TopUpStageHeading(
                        title: 'How many credits do you need?',
                        subtitle: 'Credits pay for your bookings.',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TopUpAmountCard(
                        details: const CreditPaymentDetails(
                          bankName: 'Bank',
                          accountName: 'Account',
                          accountNumber: '0000',
                          creditPriceCentavos: 100,
                          commissionBps: 0,
                        ),
                        amount: 100,
                        isCustomAmount: false,
                        hasValidAmount: true,
                        amountErrorMessage: null,
                        enabled: false,
                        customAmountController: _customAmount,
                        onSelectPresetOrCustom: (_) {},
                        onCustomAmountChanged: (_) {},
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const TopUpHowItWorksCard(),
                    ],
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

class const _TopUpStageActionBar({
  required this.horizontalPadding,
  required this.state,
  required this.onNext,
  required this.onSubmit,
}) extends StatelessWidget {
  final double horizontalPadding;
  final TopUpState state;
  final VoidCallback onNext;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    final String summaryText;
    final bool showReadyPill;
    switch (state.step) {
      case TopUpStep.amount:
        summaryText = state.hasValidAmount
            ? '${formatPesoAmount(state.totalPesos)} · ${state.amount} credits'
            : 'Enter 50 to 5,000 credits to continue';
        showReadyPill = false;
      case TopUpStep.payment:
        summaryText =
            'Transfer ${formatPesoAmount(state.totalPesos)}, then upload receipt';
        showReadyPill = false;
      case TopUpStep.proof:
        summaryText = state.proof == null
            ? 'Add your payment screenshot to submit'
            : '${formatPesoAmount(state.totalPesos)} · ${state.amount} credits';
        showReadyPill = state.canSubmit;
    }

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
      ),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        AppSpacing.md,
        horizontalPadding,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSize(
            duration: AppMotion.resolveDuration(context, AppMotion.fast),
            curve: AppMotion.easeOut,
            alignment: Alignment.topCenter,
            child: state.submitErrorMessage != null
                ? Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Semantics(
                      liveRegion: true,
                      container: true,
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 1),
                              child: AppIcon(
                                AppIcons.alertCircle,
                                size: 15,
                                color: colorScheme.onErrorContainer,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                state.submitErrorMessage!,
                                key: const ValueKey<String>(
                                  'driver-top-up-error',
                                ),
                                style: textStyles.bodySmall?.copyWith(
                                  color: colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  summaryText,
                  style: textStyles.labelMedium?.tabular.copyWith(
                    color: showReadyPill || state.step == TopUpStep.amount
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                    fontWeight: showReadyPill
                        ? AppFontWeight.strong
                        : AppFontWeight.regular,
                  ),
                ),
              ),
              if (showReadyPill)
                Text(
                  'Ready',
                  style: textStyles.labelSmall?.copyWith(
                    color: context.semanticColors.success,
                    fontWeight: AppFontWeight.strong,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (state.step == TopUpStep.proof)
            FilledButton(
              key: const ValueKey<String>('driver-top-up-submit'),
              onPressed: state.canSubmit ? onSubmit : null,
              style: AppQuietInteraction.filledButtonStyle(context),
              child: state.isSubmitting
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.onPrimary,
                        semanticsLabel: 'Sending top up',
                      ),
                    )
                  : const Text('Send for review'),
            )
          else
            FilledButton(
              key: const ValueKey<String>('driver-top-up-next'),
              onPressed:
                  (state.step == TopUpStep.amount
                      ? state.canAdvanceFromAmount
                      : state.canAdvanceFromPayment)
                  ? onNext
                  : null,
              style: AppQuietInteraction.filledButtonStyle(context),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      state.step == TopUpStep.amount
                          ? 'Continue to payment'
                          : "I've paid, upload receipt",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppIcon(
                    AppIcons.arrowRight,
                    size: 16,
                    color:
                        (state.step == TopUpStep.amount
                            ? state.canAdvanceFromAmount
                            : state.canAdvanceFromPayment)
                        ? colorScheme.onPrimary
                        : colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
