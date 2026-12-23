import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/safe_navigation.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/auth/presentation/bloc/verify_otp/verify_otp_bloc.dart';
import 'package:passenger/src/features/home/home_routes.dart';

class const VerifyOtpPage({
  super.key,
  required this.email,
  required this.verifyOtpBloc,
  this.isForgotPassword = false,
}) extends StatelessWidget {
  final String email;
  final VerifyOtpBloc verifyOtpBloc;
  final bool isForgotPassword;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<VerifyOtpBloc>(
      create: (_) => verifyOtpBloc..add(const VerifyOtpTimerStarted()),
      child: _VerifyOtpPageContent(
        email: email,
        isForgotPassword: isForgotPassword,
      ),
    );
  }
}

class const _VerifyOtpPageContent({
  required this.email,
  required this.isForgotPassword,
}) extends StatefulWidget {
  final String email;
  final bool isForgotPassword;

  @override
  State<_VerifyOtpPageContent> createState() => _VerifyOtpPageContentState();
}

class _VerifyOtpPageContentState extends State<_VerifyOtpPageContent> {
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String? _dismissedError;

  @override
  void initState() {
    super.initState();
    _otpController.addListener(_onOtpChanged);
  }

  @override
  void dispose() {
    _otpController.removeListener(_onOtpChanged);
    _otpController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  static String? _errorOf(VerifyOtpState state) => switch (state) {
    VerifyOtpFailure(:final errorMessage) => errorMessage,
    VerifyOtpResendFailure(:final errorMessage) => errorMessage,
    _ => null,
  };

  void _onOtpChanged() {
    setState(() {
      _dismissedError = _errorOf(BlocProvider.of<VerifyOtpBloc>(context).state);
    });
  }

  void _triggerVerify(String code) {
    _dismissedError = null;
    FocusScope.of(context).unfocus();
    BlocProvider.of<VerifyOtpBloc>(context)
        .add(VerifyOtpSubmitted(email: widget.email, code: code));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VerifyOtpBloc, VerifyOtpState>(
      listener: (context, state) {
        if (state is VerifyOtpSuccess) {
          unawaited(HapticFeedback.lightImpact());
          if (widget.isForgotPassword) {
            unawaited(
              ResetPasswordConfirmRoute(
                $extra: ResetPasswordConfirmRouteExtra(
                  email: widget.email,
                  code: _otpController.text,
                ),
              ).push<void>(context),
            );
          } else {
            BlocProvider.of<SessionBloc>(context).add(const SessionStarted());
            const HomeRoute().go(context);
          }
        } else if (state is VerifyOtpResent) {
          _otpController.clear();
          unawaited(HapticFeedback.lightImpact());
          AppSnackBar.show(
            context,
            'Verification code sent.',
            tone: AppSnackBarTone.info,
          );
        }
      },
      builder: (context, state) {
        final busy = state is VerifyOtpLoading || state is VerifyOtpResending;
        final stateError = _errorOf(state);
        final error = stateError == _dismissedError ? null : stateError;
        final seconds = state.secondsRemaining;
        final canResend = state.canResend;
        return AppAuthLayout(
          onBack: () => context.popOrGoRoute(const SignInRoute()),
          picture: const AppIllustrationPicture(
            AppIllustration.caughtUp,
            height: 112,
          ),
          title: 'Check your email',
          description:
              'We sent a 6-digit verification code to ${widget.email.trim()}.',
          descriptionHighlight: widget.email.trim(),
          footer: FilledButton(
            onPressed: _otpController.text.length == 6 && !busy
                ? () => _triggerVerify(_otpController.text)
                : null,
            child: state is VerifyOtpLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: context.colorScheme.onSurfaceVariant,
                      strokeWidth: 2,
                      semanticsLabel: 'Verifying code',
                    ),
                  )
                : const Text('Verify code'),
          ),
          children: [
            AppVerificationCodeField(
              controller: _otpController,
              focusNode: _focusNode,
              enabled: !busy,
              autofocus: true,
              errorText: error,
              onSubmitted: (code) {
                if (code.length == 6 && !busy) {
                  _triggerVerify(code);
                }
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
                  onPressed: canResend && !busy
                      ? () {
                          _dismissedError = null;
                          BlocProvider.of<VerifyOtpBloc>(
                            context,
                          ).add(VerifyOtpResendRequested(email: widget.email));
                        }
                      : null,
                  child: Text(
                    state is VerifyOtpResending
                        ? 'Sending…'
                        : canResend
                        ? 'Resend code'
                        : 'Resend in ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                    style: !canResend && state is! VerifyOtpResending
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
