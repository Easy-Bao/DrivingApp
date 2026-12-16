import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_cubit.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_state.dart';
import 'package:driver/src/features/credits/presentation/widgets/credit_sections.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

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
    return BlocBuilder<TopUpCubit, TopUpState>(
      builder: (context, state) {
        final cubit = BlocProvider.of<TopUpCubit>(context);
        final submitted = state.created != null;
        return PopScope<Object?>(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop || state.isSubmitting) return;
            _close(submitted);
          },
          child: AppSecondaryPage(
            title: 'Top up',
            onBack: () {
              if (!state.isSubmitting) _close(submitted);
            },
            maxWidth: AppLayout.pageMaxWidth,
            child: _buildBody(context, state, cubit),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, TopUpState state, TopUpCubit cubit) {
    final created = state.created;
    if (created != null) {
      return SingleChildScrollView(
        child: AppCompletionView(
          title: 'Top up sent',
          message:
              '${created.amount} credits will be added once your payment is confirmed.',
          summary: TripReference(
            id: created.reference,
            label: 'Top up ID',
            expanded: true,
          ),
          primaryActionLabel: 'Done',
          onPrimaryAction: () => _close(true),
        ),
      );
    }
    final details = state.details;
    if (details == null) {
      if (state.loadErrorMessage case final message?) {
        return AppRetryErrorView(
          title: 'Top ups are unavailable',
          message: message,
          onRetry: () => unawaited(cubit.load()),
        );
      }
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Loading payment details',
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth < 360
            ? AppLayout.pagePadding
            : AppLayout.pagePaddingWide;
        return ListView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            AppSpacing.lg,
            horizontalPadding,
            AppSpacing.xxxl,
          ),
          children: [
            const CreditSectionTitle('Amount'),
            const SizedBox(height: AppSpacing.md),
            _AmountPicker(
              selected: state.isCustomAmount ? null : state.amount,
              enabled: !state.isSubmitting,
              onSelected: (value) => _selectPresetOrCustom(cubit, value),
            ),
            if (state.isCustomAmount) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const ValueKey<String>('driver-top-up-custom-amount'),
                controller: _customAmount,
                enabled: !state.isSubmitting,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 4,
                textInputAction: TextInputAction.done,
                onChanged: cubit.setCustomAmount,
                decoration: InputDecoration(
                  labelText: 'Custom credits',
                  hintText: '50 to 5,000',
                  errorText: state.amountErrorMessage,
                  counterText: '',
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Text(
              state.hasValidAmount
                  ? 'Send ${formatPesoAmount(state.amount.toDouble())} for '
                        '${state.amount} credits.'
                  : 'Enter 50 to 5,000 credits (₱1 per credit).',
              key: const ValueKey<String>('driver-top-up-amount-note'),
              style: context.textStyles.bodyMedium?.tabular.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            const CreditSectionTitle('Pay with your bank app'),
            const SizedBox(height: AppSpacing.md),
            _PaymentDetailsCard(
              details: details,
              qrCode: state.qrCode,
              isLoadingQrCode: state.isLoadingQrCode,
              qrCodeErrorMessage: state.qrCodeErrorMessage,
              onRetryQrCode: () => unawaited(cubit.retryQrCode()),
            ),
            const SizedBox(height: AppSpacing.xxl),
            const CreditSectionTitle('Proof of payment'),
            const SizedBox(height: AppSpacing.md),
            _ProofPicker(
              proof: state.proof,
              enabled: !state.isSubmitting,
              onChoose: () => unawaited(_chooseProof()),
              onRemove: cubit.removeProof,
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              key: const ValueKey<String>('driver-top-up-reference'),
              controller: _payerReference,
              enabled: !state.isSubmitting,
              maxLength: 64,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Reference number (optional)',
                hintText: 'e.g. InstaPay or bank transfer ref',
                counterText: '',
              ),
            ),
            if (state.submitErrorMessage case final message?) ...[
              const SizedBox(height: AppSpacing.md),
              Semantics(
                liveRegion: true,
                container: true,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: context.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: context.colorScheme.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    message,
                    key: const ValueKey<String>('driver-top-up-error'),
                    style: context.textStyles.bodySmall?.copyWith(
                      color: context.colorScheme.onErrorContainer,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              key: const ValueKey<String>('driver-top-up-submit'),
              onPressed: state.canSubmit
                  ? () => unawaited(
                      cubit.submit(payerReference: _payerReference.text),
                    )
                  : null,
              style: AppQuietInteraction.filledButtonStyle(context),
              child: state.isSubmitting
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.colorScheme.onPrimary,
                        semanticsLabel: 'Sending top up',
                      ),
                    )
                  : const Text('Send for review'),
            ),
          ],
        );
      },
    );
  }
}

class const _AmountPicker({
  required this.selected,
  required this.enabled,
  required this.onSelected,
}) extends StatelessWidget {
  final int? selected;
  final bool enabled;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      absorbing: !enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.6,
        child: AppSegmentedTabBar<int?>(
          selectedValue: selected,
          onSelected: onSelected,
          indicatorKey: 'driver-top-up-amount-indicator',
          itemKeyPrefix: 'driver-top-up-amount',
          options: [
            for (final amount in CreditTopUp.suggestedAmounts)
              AppSegmentedTabOption<int?>(
                value: amount,
                label: '$amount',
                keySuffix: '$amount',
              ),
            const AppSegmentedTabOption<int?>(
              value: null,
              label: 'Other',
              keySuffix: 'other',
            ),
          ],
        ),
      ),
    );
  }
}

class const _PaymentDetailsCard({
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (qrCode != null)
            Center(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: colorScheme.outlineVariant),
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
            )
          else if (isLoadingQrCode)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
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
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                children: [
                  Text(
                    error,
                    key: const ValueKey<String>('driver-top-up-qr-error'),
                    textAlign: TextAlign.center,
                    style: textStyles.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(
                    key: const ValueKey<String>('driver-top-up-qr-retry'),
                    style: AppQuietInteraction.textButtonStyle(colorScheme),
                    onPressed: onRetryQrCode,
                    child: const Text('Retry QR code'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          _DetailRow(label: 'Bank', value: details.bankName),
          const SizedBox(height: AppSpacing.sm),
          _DetailRow(label: 'Account name', value: details.accountName),
          const SizedBox(height: AppSpacing.md),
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

class const _DetailRow({required this.label, required this.value})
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
              style: textStyles.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textStyles.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _ProofPicker({
  required this.proof,
  required this.enabled,
  required this.onChoose,
  required this.onRemove,
}) extends StatelessWidget {
  final Uint8List? proof;
  final bool enabled;
  final VoidCallback onChoose;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final proof = this.proof;
    final colorScheme = context.colorScheme;
    if (proof == null) {
      return OutlinedButton(
        key: const ValueKey<String>('driver-top-up-add-proof'),
        style: AppQuietInteraction.outlinedButtonStyle(context),
        onPressed: enabled ? onChoose : null,
        child: const Text('Add payment screenshot'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: colorScheme.outlineVariant),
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
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            TextButton(
              style: AppQuietInteraction.textButtonStyle(colorScheme),
              onPressed: enabled ? onChoose : null,
              child: const Text('Change'),
            ),
            TextButton(
              style: AppQuietInteraction.textButtonStyle(colorScheme).copyWith(
                foregroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.disabled)
                      ? colorScheme.onSurface.withValues(alpha: 0.38)
                      : colorScheme.error,
                ),
              ),
              onPressed: enabled ? onRemove : null,
              child: const Text('Remove'),
            ),
          ],
        ),
      ],
    );
  }
}
