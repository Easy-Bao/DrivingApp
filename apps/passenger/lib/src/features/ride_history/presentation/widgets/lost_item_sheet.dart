import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/active_ride/active_ride.dart';

Future<LostItemReport?> showLostItemSheet(
  BuildContext context, {
  required Future<(LostItemReport?, String?)> Function(String description)
  onSubmit,
}) {
  return showModalBottomSheet<LostItemReport>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.colorScheme.surfaceContainerLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (_) => LostItemForm(onSubmit: onSubmit),
  );
}

class LostItemForm extends StatefulWidget {
  const LostItemForm({super.key, required this.onSubmit});

  final Future<(LostItemReport?, String?)> Function(String description)
  onSubmit;

  @override
  State<LostItemForm> createState() => _LostItemFormState();
}

class _LostItemFormState extends State<LostItemForm> {
  final _controller = TextEditingController();
  String? _errorMessage;
  bool _isSubmitting = false;
  LostItemReport? _report;

  bool get _canSubmit => !_isSubmitting && _controller.text.trim().isNotEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final (report, error) = await widget.onSubmit(_controller.text.trim());
    if (!mounted) return;
    if (report == null) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = error ?? 'Unable to send the report. Try again.';
      });
      return;
    }
    FocusScope.of(context).unfocus();
    unawaited(HapticFeedback.mediumImpact());
    setState(() {
      _isSubmitting = false;
      _report = report;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final report = _report;
    if (report != null) {
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: AppCompletionView(
            title: 'Report sent',
            message: 'Your driver will check the vehicle. You will get the answer in Inbox.',
            primaryActionLabel: 'Done',
            onPrimaryAction: () => Navigator.of(context).pop(report),
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xxl,
            AppSpacing.xs,
            AppSpacing.xxl,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Report a lost item',
                  style: context.textStyles.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Describe what you left so your driver can check the vehicle.',
                style: context.textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                key: const ValueKey('lost-item-description'),
                controller: _controller,
                minLines: 3,
                maxLines: 5,
                maxLength: 500,
                enabled: !_isSubmitting,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() => _errorMessage = null),
                decoration: const InputDecoration(
                  labelText: 'Item',
                  hintText: 'Black umbrella, left on the back seat',
                  alignLabelWithHint: true,
                ),
              ),
              if (_errorMessage case final error?) ...[
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: context.textStyles.bodyMedium?.copyWith(
                      color: colors.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const ValueKey('lost-item-submit'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSize.controlHeight),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                onPressed: _canSubmit ? _submit : null,
                child: Text(_isSubmitting ? 'Sending…' : 'Send to driver'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RideDetailsLostItemStatus extends StatelessWidget {
  const RideDetailsLostItemStatus({super.key, required this.report});

  final LostItemReport report;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final (title, background, foreground) = switch (report.status) {
      LostItemStatus.pending => (
        'Lost item reported. Waiting for your driver.',
        colors.surfaceContainerLow,
        colors.onSurface,
      ),
      LostItemStatus.found => (
        'Your driver found your item.',
        context.semanticColors.successContainer,
        context.semanticColors.onSuccessContainer,
      ),
      LostItemStatus.notFound => (
        'Your driver could not find your item.',
        colors.surfaceContainerLow,
        colors.onSurface,
      ),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        key: const ValueKey('passenger-lost-item-status'),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: context.textStyles.labelLarge?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              report.description,
              style: context.textStyles.bodySmall?.copyWith(color: foreground),
            ),
            if (report.driverNote.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Driver note: ${report.driverNote}',
                style: context.textStyles.bodySmall?.copyWith(
                  color: foreground,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
