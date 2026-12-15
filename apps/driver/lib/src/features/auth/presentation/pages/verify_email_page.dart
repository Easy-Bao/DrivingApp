import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/auth/presentation/bloc/verify_email/verify_email_bloc.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class const VerifyEmailPage({
  super.key,
  required this.email,
  required this.bloc,
}) extends StatelessWidget {
  final String email;
  final VerifyEmailBloc bloc;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<VerifyEmailBloc>(
      create: (_) => bloc..add(const VerifyEmailTimerStarted()),
      child: _VerifyEmailContent(email: email),
    );
  }
}

class const _VerifyEmailContent({required this.email}) extends StatefulWidget {
  final String email;

  @override
  State<_VerifyEmailContent> createState() => _VerifyEmailContentState();
}

class _VerifyEmailContentState extends State<_VerifyEmailContent> {
  final TextEditingController _codeController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String? _dismissedError;

  @override
  void initState() {
    super.initState();
    _codeController.addListener(_onCodeChanged);
  }

  @override
  void dispose() {
    _codeController
      ..removeListener(_onCodeChanged)
      ..dispose();
    _focusNode.dispose();
    super.dispose();
  }

  static String? _errorOf(VerifyEmailState state) => switch (state) {
    VerifyEmailFailure(:final message) => message,
    VerifyEmailResendFailure(:final message) => message,
    _ => null,
  };

  void _onCodeChanged() => setState(() {
    _dismissedError = _errorOf(BlocProvider.of<VerifyEmailBloc>(context).state);
  });

  void _verify(String code) {
    _dismissedError = null;
    FocusScope.of(context).unfocus();
    BlocProvider.of<VerifyEmailBloc>(context)
        .add(VerifyEmailSubmitted(email: widget.email, code: code));
  }

  void _onVerified() {
    unawaited(HapticFeedback.lightImpact());
    TextInput.finishAutofillContext();
    const DriverVerificationRoute().go(context);
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.email.trim();
    return BlocConsumer<VerifyEmailBloc, VerifyEmailState>(
      listener: (context, state) {
        if (state is VerifyEmailSuccess) {
          _onVerified();
        } else if (state is VerifyEmailResent) {
          _codeController.clear();
          unawaited(HapticFeedback.lightImpact());
          AppSnackBar.show(
            context,
            'New code sent.',
            tone: AppSnackBarTone.info,
          );
        }
      },
      builder: (context, state) {
        final isVerifying = state is VerifyEmailVerifying;
        final busy = isVerifying || state is VerifyEmailResending;
        final stateError = _errorOf(state);
        final error = stateError == _dismissedError ? null : stateError;
        final seconds = state.secondsRemaining;
        final canResend = state.canResend;
        final hasFullCode = _codeController.text.length == 6;
        return AppAuthLayout(
          onBack: () {
            if (!busy) context.pop();
          },
          title: 'Check your email',
          description: 'We sent a 6-digit code to $email.',
          descriptionHighlight: email,
          footer: FilledButton(
            key: const ValueKey<String>('driver-verify-submit'),
            onPressed: hasFullCode && !busy
                ? () => _verify(_codeController.text)
                : null,
            child: isVerifying
                ? SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      color: context.colorScheme.onSurfaceVariant,
                      strokeWidth: 2,
                      semanticsLabel: 'Verifying code',
                    ),
                  )
                : const Text('Verify and continue'),
          ),
          children: [
            AppVerificationCodeField(
              key: const ValueKey<String>('driver-verify-code'),
              controller: _codeController,
              focusNode: _focusNode,
              enabled: !busy,
              autofocus: true,
              errorText: error,
              onSubmitted: (code) {
                if (code.length == 6 && !busy) _verify(code);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Didn’t get a code?',
                  style: context.textStyles.bodySmall?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                TextButton(
                  key: const ValueKey<String>('driver-verify-resend'),
                  onPressed: canResend && !busy
                      ? () {
                          _dismissedError = null;
                          BlocProvider.of<VerifyEmailBloc>(context)
                              .add(VerifyEmailResendRequested(widget.email));
                        }
                      : null,
                  child: Text(
                    state is VerifyEmailResending
                        ? 'Sending…'
                        : canResend
                        ? 'Resend code'
                        : 'Resend in ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                    style: !canResend && state is! VerifyEmailResending
                        ? context.textStyles.labelLarge?.tabular
                        : null,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
