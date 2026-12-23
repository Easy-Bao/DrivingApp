import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_in/sign_in_bloc.dart';
import 'package:driver/src/features/auth/presentation/validation/auth_form_validator.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({
    super.key,
    required this.signInBloc,
    this.sessionExpired = false,
  });

  final SignInBloc signInBloc;
  final bool sessionExpired;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SignInBloc>(
      create: (_) => signInBloc,
      child: _SigninPageContent(sessionExpired: sessionExpired),
    );
  }
}

class _SigninPageContent extends StatefulWidget {
  const _SigninPageContent({this.sessionExpired = false});

  final bool sessionExpired;

  @override
  State<_SigninPageContent> createState() => _SigninPageContentState();
}

class _SigninPageContentState extends State<_SigninPageContent> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _isPasswordVisible = false;
  bool _rememberMe = false;
  late bool _showSessionExpiredNotice = widget.sessionExpired;
  String? _emailError;
  String? _passwordError;
  String? _dismissedError;

  @override
  void didUpdateWidget(covariant _SigninPageContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sessionExpired && !oldWidget.sessionExpired) {
      _showSessionExpiredNotice = true;
    }
  }

  @override
  void dispose() {
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearSignInError(BuildContext context) {
    final state = BlocProvider.of<SignInBloc>(context).state;
    if (state is SignInFailure && state.errorMessage != _dismissedError) {
      setState(() => _dismissedError = state.errorMessage);
    }
  }

  void _submitSignIn(BuildContext context) {
    if (BlocProvider.of<SignInBloc>(context).state is SignInLoading) return;
    _dismissedError = null;
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _emailError = authFormValidator.email(email);
      _passwordError = authFormValidator.currentPassword(password);
    });

    if (_emailError != null || _passwordError != null) {
      (_emailError != null ? _emailFocus : _passwordFocus).requestFocus();
      return;
    }

    if (_showSessionExpiredNotice) {
      setState(() => _showSessionExpiredNotice = false);
    }

    BlocProvider.of<SignInBloc>(context).add(
      SignInSubmitted(
        email: email,
        password: password,
        rememberMe: _rememberMe,
      ),
    );
  }

  void _signInWithGoogle(BuildContext context) {
    _dismissedError = null;
    FocusScope.of(context).unfocus();
    if (_showSessionExpiredNotice) {
      setState(() => _showSessionExpiredNotice = false);
    }
    BlocProvider.of<SignInBloc>(context).add(const SignInWithGoogleRequested());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SignInBloc, SignInState>(
      listener: (context, state) {
        if (state is SignInSuccess) {
          TextInput.finishAutofillContext();
          const DashboardRoute().go(context);
        } else if (state is SignInGoogleProfileNeeded) {
          unawaited(SignUpRoute($extra: state.draft).push<void>(context));
        }
      },
      builder: (context, state) {
        final isLoading = state is SignInLoading;
        final isGoogleLoading = state is SignInLoading && state.viaGoogle;
        return AppAuthLayout(
          picture: const AppRideScene(vehicleType: 'tricycle', height: 120),
          title: 'Sign in to drive',
          description: 'Sign in to manage your rides and earnings.',
          footer: TextButton(
            onPressed: () => unawaited(
              const DriverTermsOfServiceRoute().push<void>(context),
            ),
            child: Text.rich(
              TextSpan(
                text: 'By signing in, you agree to the RideCo ',
                children: [
                  TextSpan(
                    text: 'Terms of Service.',
                    style: context.textStyles.bodySmall?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: context.textStyles.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          children: [
            AnimatedSize(
              duration: AppMotion.resolveDuration(context, AppMotion.fast),
              curve: AppMotion.easeOut,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_showSessionExpiredNotice && state is! SignInFailure) ...[
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        key: const ValueKey<String>(
                          'driver-session-expired-notice',
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: context.semanticColors.warningContainer,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: Text(
                          'Your session expired. Sign in again to continue.',
                          style: context.textStyles.bodySmall?.copyWith(
                            color: context.semanticColors.onWarningContainer,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (state is SignInFailure &&
                      state.errorMessage != _dismissedError) ...[
                    AppErrorBanner(
                      message: state.errorMessage,
                      onRetry: () => _submitSignIn(context),
                      onDismiss: () => _clearSignInError(context),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ],
              ),
            ),
            AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Email', style: context.textStyles.labelMedium),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    enabled: !isLoading,
                    controller: _emailController,
                    focusNode: _emailFocus,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [
                      AutofillHints.username,
                      AutofillHints.email,
                    ],
                    autocorrect: false,
                    textCapitalization: TextCapitalization.none,
                    onChanged: (_) {
                      if (_emailError != null) {
                        setState(() => _emailError = null);
                      }
                      _clearSignInError(context);
                    },
                    decoration: InputDecoration(
                      hintText: 'you@example.com',
                      errorText: _emailError,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Password', style: context.textStyles.labelMedium),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    enabled: !isLoading,
                    obscureText: !_isPasswordVisible,
                    controller: _passwordController,
                    focusNode: _passwordFocus,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    autocorrect: false,
                    enableSuggestions: false,
                    onSubmitted: (_) => _submitSignIn(context),
                    onChanged: (_) {
                      if (_passwordError != null) {
                        setState(() => _passwordError = null);
                      }
                      _clearSignInError(context);
                    },
                    decoration: InputDecoration(
                      hintText: 'Enter your password',
                      errorText: _passwordError,
                      suffixIcon: IconButton(
                        tooltip: _isPasswordVisible
                            ? 'Hide password'
                            : 'Show password',
                        onPressed: isLoading
                            ? null
                            : () => setState(
                                () => _isPasswordVisible = !_isPasswordVisible,
                              ),
                        icon: AppIcon(
                          _isPasswordVisible ? AppIcons.eye : AppIcons.eyeOff,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            _buildSignInOptions(context, isLoading),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: isLoading ? null : () => _submitSignIn(context),
              child: isLoading && !isGoogleLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: context.colorScheme.onSurfaceVariant,
                        strokeWidth: 2,
                        semanticsLabel: 'Signing in',
                      ),
                    )
                  : const Text('Sign in'),
            ),
            const SizedBox(height: AppSpacing.lg),
            const AppLabeledDivider(label: 'or'),
            const SizedBox(height: AppSpacing.lg),
            GoogleSignInButton(
              key: const ValueKey<String>('driver-signin-google'),
              isLoading: isGoogleLoading,
              onPressed: isLoading ? null : () => _signInWithGoogle(context),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Don’t have an account?',
                  style: context.textStyles.bodySmall?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                TextButton(
                  key: const ValueKey<String>('driver-signin-create-account'),
                  onPressed: isLoading
                      ? null
                      : () =>
                            unawaited(const SignUpRoute().push<void>(context)),
                  child: const Text('Sign up'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildSignInOptions(BuildContext context, bool isLoading) {
    final remember = Semantics(
      checked: _rememberMe,
      child: TextButton(
        key: const ValueKey<String>('driver-signin-remember-me'),
        onPressed: isLoading
            ? null
            : () => setState(() => _rememberMe = !_rememberMe),
        style:
            TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, AppSize.minimumTouchTarget),
              splashFactory: NoSplash.splashFactory,
            ).copyWith(
              overlayColor: AppQuietInteraction.focusOverlay(
                context.colorScheme.primary,
              ),
            ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: ExcludeFocus(
                child: IgnorePointer(
                  child: Checkbox(
                    value: _rememberMe,
                    onChanged: isLoading
                        ? null
                        : (value) =>
                              setState(() => _rememberMe = value ?? false),
                  ),
                ),
              ),
            ),
            const Flexible(child: Text('Remember me')),
          ],
        ),
      ),
    );
    final forgot = TextButton(
      onPressed: isLoading
          ? null
          : () => unawaited(const ForgotPasswordRoute().push<void>(context)),
      child: const Text('Forgot password?'),
    );
    if (MediaQuery.sizeOf(context).width < 348 ||
        MediaQuery.textScalerOf(context).scale(14) > 20) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(alignment: Alignment.centerLeft, child: remember),
          Align(alignment: Alignment.centerRight, child: forgot),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: Align(alignment: Alignment.centerLeft, child: remember),
        ),
        Expanded(
          child: Align(alignment: Alignment.centerRight, child: forgot),
        ),
      ],
    );
  }
}
