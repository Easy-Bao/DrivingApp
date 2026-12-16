import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_cubit.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_state.dart';
import 'package:driver/src/features/credits/presentation/widgets/credit_sections.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

class const TopUpPage({super.key, this.pickProof, this.onClose})
    extends StatefulWidget {
  final Future<Uint8List?> Function()? pickProof;
  final ValueChanged<bool>? onClose;

  @override
  State<TopUpPage> createState() => _TopUpPageState();
}

class _TopUpPageState extends State<TopUpPage> {
  final _payerReference = TextEditingController();
  bool _isPicking = false;

  @override
  void dispose() {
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

  Future<void> _chooseProof() async {
    if (_isPicking) return;
    _isPicking = true;
    try {
      final bytes = await (widget.pickProof ?? _pickFromGallery)();
      if (!mounted || bytes == null) return;
      BlocProvider.of<TopUpCubit>(context).attachProof(bytes);
    } catch (error) {
      developer.log('Unable to load the payment screenshot.', error: error);
      if (!mounted) return;
      BlocProvider.of<TopUpCubit>(context).attachProof(Uint8List(0));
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
        return Uint8List(TopUpCubit.maxProofBytes + 1);
      }
      return await picked.readAsBytes();
    } finally {
      if (Platform.isAndroid || Platform.isIOS) {
        try {
          await File(picked.path).delete();
        } on FileSystemException catch (error) {
          developer.log('Unable to delete the picked copy.', error: error);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppSecondaryPage(
      title: 'Top up',
      onBack: () => _close(false),
      maxWidth: AppLayout.pageMaxWidth,
      child: BlocBuilder<TopUpCubit, TopUpState>(
        builder: (context, state) {
          final cubit = BlocProvider.of<TopUpCubit>(context);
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
                    selected: state.amount,
                    onSelected: cubit.selectAmount,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Send ${formatPesoAmount(state.amount.toDouble())} for '
                    '${state.amount} credits.',
                    key: const ValueKey<String>('driver-top-up-amount-note'),
                    style: context.textStyles.bodyMedium?.tabular.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  const CreditSectionTitle('Pay with your bank app'),
                  const SizedBox(height: AppSpacing.md),
                  _PaymentDetailsCard(details: details, qrCode: state.qrCode),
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
                      counterText: '',
                    ),
                  ),
                  if (state.submitErrorMessage case final message?) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      message,
                      key: const ValueKey<String>('driver-top-up-error'),
                      style: context.textStyles.bodySmall?.copyWith(
                        color: context.colorScheme.error,
                        fontWeight: FontWeight.w500,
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
                              color: context.colorScheme.primary,
                              semanticsLabel: 'Sending top up',
                            ),
                          )
                        : const Text('Send for review'),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class const _AmountPicker({required this.selected, required this.onSelected})
    extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return AppSegmentedTabBar<int>(
      selectedValue: selected,
      onSelected: onSelected,
      indicatorKey: 'driver-top-up-amount-indicator',
      itemKeyPrefix: 'driver-top-up-amount',
      options: [
        for (final amount in CreditTopUp.suggestedAmounts)
          AppSegmentedTabOption(
            value: amount,
            label: '$amount',
            keySuffix: '$amount',
          ),
      ],
    );
  }
}

class const _PaymentDetailsCard({required this.details, required this.qrCode})
    extends StatelessWidget {
  final CreditPaymentDetails details;
  final Uint8List? qrCode;

  @override
  Widget build(BuildContext context) {
    final qrCode = this.qrCode;
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (qrCode != null)
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: ColoredBox(
                  color: Colors.white,
                  child: Image.memory(
                    qrCode,
                    key: const ValueKey<String>('driver-top-up-qr'),
                    width: 220,
                    height: 220,
                    fit: BoxFit.contain,
                    semanticLabel: 'Payment QR code',
                    gaplessPlayback: true,
                  ),
                ),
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
    if (proof == null) {
      return OutlinedButton(
        key: const ValueKey<String>('driver-top-up-add-proof'),
        onPressed: enabled ? onChoose : null,
        child: const Text('Add payment screenshot'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Image.memory(
            proof,
            key: const ValueKey<String>('driver-top-up-proof'),
            height: 200,
            fit: BoxFit.cover,
            semanticLabel: 'Payment screenshot',
            gaplessPlayback: true,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            TextButton(
              onPressed: enabled ? onChoose : null,
              child: const Text('Change'),
            ),
            TextButton(
              onPressed: enabled ? onRemove : null,
              child: const Text('Remove'),
            ),
          ],
        ),
      ],
    );
  }
}
