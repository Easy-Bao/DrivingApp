import 'dart:async';
import 'dart:convert';

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show TextInput;
import 'package:material_ui/material_ui.dart';

const _minimumPasswordLength = 8;
const _maximumPasswordBytes = 72;

/// Lets a signed-in user replace their password.
class AppChangePasswordPage extends StatefulWidget {
  const AppChangePasswordPage({
    super.key,
    required this.onBack,
    required this.onSubmit,
    required this.onChanged,
  });

  final VoidCallback onBack;

  /// Returns a message to show when the change fails, or null when it worked.
  final Future<String?> Function(String currentPassword, String newPassword)
  onSubmit;

  /// Called after the password was changed.
  final VoidCallback onChanged;

  @override
  State<AppChangePasswordPage> createState() => _AppChangePasswordPageState();
}

class _AppChangePasswordPageState extends State<AppChangePasswordPage> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirmation = TextEditingController();
  bool _visible = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  String? _validate() {
    final current = _current.text;
    final next = _next.text;
    if (current.isEmpty) return 'Enter your current password.';
    if (next.length < _minimumPasswordLength) {
      return 'Use at least $_minimumPasswordLength characters.';
    }
    if (utf8.encode(next).length > _maximumPasswordBytes) {
      return 'Use a shorter password.';
    }
    if (next == current) return 'Choose a different password.';
    if (next != _confirmation.text) return 'Passwords do not match.';
    return null;
  }

  Future<void> _submit() async {
    if (_busy) return;
    final invalid = _validate();
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final failure = await widget.onSubmit(_current.text, _next.text);
    if (!mounted) return;
    if (failure == null) {
      TextInput.finishAutofillContext();
      widget.onChanged();
      return;
    }
    setState(() {
      _busy = false;
      _error = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppSecondaryPage(
      title: 'Change password',
      onBack: widget.onBack,
      maxWidth: 600,
      child: AutofillGroup(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppLayout.pagePaddingWide,
            AppSpacing.md,
            AppLayout.pagePaddingWide,
            48,
          ),
          children: [
            Text(
              'You will stay signed in here. Other devices will be signed out.',
              style: context.textStyles.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _PasswordInput(
              key: const ValueKey<String>('change-password-current'),
              label: 'Current password',
              controller: _current,
              visible: _visible,
              enabled: !_busy,
              autofillHint: AutofillHints.password,
              onToggle: () => setState(() => _visible = !_visible),
            ),
            const SizedBox(height: AppSpacing.lg),
            _PasswordInput(
              key: const ValueKey<String>('change-password-new'),
              label: 'New password',
              controller: _next,
              visible: _visible,
              enabled: !_busy,
              autofillHint: AutofillHints.newPassword,
              onToggle: () => setState(() => _visible = !_visible),
            ),
            const SizedBox(height: AppSpacing.lg),
            _PasswordInput(
              key: const ValueKey<String>('change-password-confirm'),
              label: 'Confirm new password',
              controller: _confirmation,
              visible: _visible,
              enabled: !_busy,
              autofillHint: AutofillHints.newPassword,
              onToggle: () => setState(() => _visible = !_visible),
              onSubmitted: () => unawaited(_submit()),
            ),
            _ErrorText(message: _error),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              key: const ValueKey<String>('change-password-submit'),
              onPressed: _busy ? null : () => unawaited(_submit()),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSize.controlHeight),
              ),
              child: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Change password'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Explains what deleting the account does and deletes it once the user
/// enters their password and confirms.
class AppDeleteAccountPage extends StatefulWidget {
  const AppDeleteAccountPage({
    super.key,
    required this.onBack,
    required this.onSubmit,
    required this.onDeleted,
    this.consequences = const [
      'Your name, email, phone number and profile are removed.',
      'You are signed out on every device.',
      'Past trips stay in the records of the other person, without your details.',
      'You can sign up again later with the same email.',
    ],
  });

  final VoidCallback onBack;

  /// Returns a message to show when deletion fails, or null when it worked.
  final Future<String?> Function(String password) onSubmit;

  /// Called after the account was deleted.
  final VoidCallback onDeleted;

  final List<String> consequences;

  @override
  State<AppDeleteAccountPage> createState() => _AppDeleteAccountPageState();
}

class _AppDeleteAccountPageState extends State<AppDeleteAccountPage> {
  final _password = TextEditingController();
  bool _visible = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_password.text.isEmpty) {
      setState(() => _error = 'Enter your password.');
      return;
    }
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Delete account?',
      message: 'This cannot be undone.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      confirmButtonKey: const ValueKey<String>('delete-account-confirm'),
      tone: AppConfirmDialogTone.destructive,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final failure = await widget.onSubmit(_password.text);
    if (!mounted) return;
    if (failure == null) {
      widget.onDeleted();
      return;
    }
    setState(() {
      _busy = false;
      _error = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return AppSecondaryPage(
      title: 'Delete account',
      onBack: widget.onBack,
      maxWidth: 600,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppLayout.pagePaddingWide,
          AppSpacing.md,
          AppLayout.pagePaddingWide,
          48,
        ),
        children: [
          for (final line in widget.consequences)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                '•  $line',
                style: textStyles.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          _PasswordInput(
            key: const ValueKey<String>('delete-account-password'),
            label: 'Password',
            controller: _password,
            visible: _visible,
            enabled: !_busy,
            autofillHint: AutofillHints.password,
            onToggle: () => setState(() => _visible = !_visible),
            onSubmitted: () => unawaited(_submit()),
          ),
          _ErrorText(message: _error),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            key: const ValueKey<String>('delete-account-submit'),
            onPressed: _busy ? null : () => unawaited(_submit()),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSize.controlHeight),
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            child: _busy
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.onError,
                    ),
                  )
                : const Text('Delete account'),
          ),
        ],
      ),
    );
  }
}

class const _ErrorText({required this.message}) extends StatelessWidget {
  final String? message;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Semantics(
        liveRegion: true,
        child: Text(
          message,
          style: context.textStyles.bodySmall?.copyWith(
            color: context.colorScheme.error,
          ),
        ),
      ),
    );
  }
}

class const _PasswordInput({
  super.key,
  required this.label,
  required this.controller,
  required this.visible,
  required this.enabled,
  required this.autofillHint,
  required this.onToggle,
  this.onSubmitted,
}) extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool visible;
  final bool enabled;
  final String autofillHint;
  final VoidCallback onToggle;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final onSubmitted = this.onSubmitted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: context.textStyles.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: controller,
          enabled: enabled,
          obscureText: !visible,
          autofillHints: [autofillHint],
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: onSubmitted == null
              ? TextInputAction.next
              : TextInputAction.done,
          onSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
          decoration: InputDecoration(
            suffixIcon: IconButton(
              tooltip: visible ? 'Hide passwords' : 'Show passwords',
              onPressed: enabled ? onToggle : null,
              icon: Icon(
                visible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
