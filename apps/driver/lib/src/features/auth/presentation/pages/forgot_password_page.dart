import 'package:design_system/design_system.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/auth/presentation/bloc/forgot_password/forgot_password_bloc.dart';
import 'package:driver/src/features/auth/presentation/validation/auth_form_validator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key, required this.forgotPasswordBloc});

  final ForgotPasswordBloc forgotPasswordBloc;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ForgotPasswordBloc>(
      create: (_) => forgotPasswordBloc,
      child: const _ForgotPasswordPageContent(),
    );
  }
}

class _ForgotPasswordPageContent extends StatefulWidget {
  const _ForgotPasswordPageContent();

  @override
  State<_ForgotPasswordPageContent> createState() =>
      _ForgotPasswordPageContentState();
}

class _ForgotPasswordPageContentState
    extends State<_ForgotPasswordPageContent> {
  final TextEditingController _emailController = TextEditingController();

  final _emailFocus = FocusNode();
  String? _emailError;
  String? _dismissedError;
  String _submittedEmail = '';

  @override
  void dispose() {
    _emailFocus.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _clearResetError(BuildContext context) {
    final state = BlocProvider.of<ForgotPasswordBloc>(context).state;
    if (state is ForgotPasswordFailure &&
        state.errorMessage != _dismissedError) {
      setState(() => _dismissedError = state.errorMessage);
    }
  }

  void _submitResetLink(BuildContext context) {
    if (BlocProvider.of<ForgotPasswordBloc>(context).state
        is ForgotPasswordLoading) {
      return;
    }
    _dismissedError = null;
    final email = _emailController.text.trim();
    final emailError = authFormValidator.email(email);
    if (emailError != null) {
      setState(() => _emailError = emailError);
      _emailFocus.requestFocus();
      return;
    }
    FocusScope.of(context).unfocus();
    _submittedEmail = email;
    BlocProvider.of<ForgotPasswordBloc>(context)
        .add(ForgotPasswordSubmitted(email: email));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ForgotPasswordBloc, ForgotPasswordState>(
      listener: (context, state) {
        if (state is ForgotPasswordSuccess) {
          ResetPasswordRoute(
            $extra: ResetPasswordRouteExtra(email: _submittedEmail),
          ).pushReplacement(context);
        }
      },
      builder: (context, state) {
        final isLoading = state is ForgotPasswordLoading;
        return AppAuthLayout(
          onBack: () => context.pop(),
          picture: const AppIllustrationPicture(
            AppIllustration.secureSignIn,
            height: 112,
          ),
          title: 'Forgot password?',
          description: 'We’ll email you a verification code. Enter the email address linked to your account.',
          footer: FilledButton(
            onPressed: isLoading ? null : () => _submitResetLink(context),
            child: isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: context.colorScheme.primary,
                      strokeWidth: 2,
                      semanticsLabel: 'Sending verification code',
                    ),
                  )
                : const Text('Send code'),
          ),
          children: [
            Text('Email address', style: context.textStyles.labelMedium),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              enabled: !isLoading,
              focusNode: _emailFocus,
              keyboardType: TextInputType.emailAddress,
              controller: _emailController,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              onChanged: (_) {
                if (_emailError != null) {
                  setState(() => _emailError = null);
                }
                _clearResetError(context);
              },
              onSubmitted: (_) => _submitResetLink(context),
              decoration: InputDecoration(
                hintText: 'you@example.com',
                errorText: _emailError,
              ),
            ),
            AnimatedSize(
              duration: AppMotion.resolveDuration(context, AppMotion.fast),
              curve: AppMotion.easeOut,
              alignment: Alignment.topCenter,
              child:
                  state is ForgotPasswordFailure &&
                      state.errorMessage != _dismissedError
                  ? Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: AppErrorBanner(
                        message: state.errorMessage,
                        onRetry: () => _submitResetLink(context),
                        onDismiss: () => _clearResetError(context),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        );
      },
    );
  }
}
