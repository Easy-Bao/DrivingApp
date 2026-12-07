import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/auth/domain/services/email_validation.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_up/sign_up_cubit.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class const SignUpPage({super.key, required this.cubit})
    extends StatelessWidget {
  final SignUpCubit cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SignUpCubit>(
      create: (_) => cubit,
      child: const _SignUpForm(),
    );
  }
}

class const _SignUpForm() extends StatefulWidget {
  @override
  State<_SignUpForm> createState() => _SignUpFormState();
}

enum _Field { name, email, phone, password, vehicleType, plateNumber }

class _SignUpFormState extends State<_SignUpForm> {
  static final RegExp _phMobilePattern = RegExp(r'^(\+639|639|09)\d{9}$');

  final Map<_Field, TextEditingController> _controllers = {
    for (final field in _Field.values) field: TextEditingController(),
  };
  final Map<_Field, FocusNode> _focusNodes = {
    for (final field in _Field.values) field: FocusNode(),
  };
  final Map<_Field, String?> _errors = {};
  bool _isPasswordVisible = false;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  String _text(_Field field) => _controllers[field]!.text.trim();

  static String _normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('63')) return '+$digits';
    if (digits.startsWith('0')) return '+63${digits.substring(1)}';
    return '+63$digits';
  }

  String? _validate(_Field field) {
    final value = _text(field);
    return switch (field) {
      _Field.name => value.isEmpty ? 'Enter your full name.' : null,
      _Field.email =>
        value.isEmpty
            ? 'Enter your email address.'
            : !isValidEmail(value)
            ? 'Enter a valid email address.'
            : null,
      _Field.phone =>
        value.isEmpty
            ? 'Enter your mobile number.'
            : !_phMobilePattern.hasMatch(
                value.replaceAll(RegExp(r'[^0-9+]'), ''),
              )
            ? 'Enter a valid mobile number, like 09171234567.'
            : null,
      _Field.password =>
        _controllers[_Field.password]!.text.length < 8
            ? 'Use at least 8 characters.'
            : null,
      _Field.vehicleType => value.isEmpty ? 'Enter your vehicle type.' : null,
      _Field.plateNumber => value.isEmpty ? 'Enter your plate number.' : null,
    };
  }

  void _submit() {
    final cubit = BlocProvider.of<SignUpCubit>(context);
    if (cubit.state is SignUpLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      for (final field in _Field.values) {
        _errors[field] = _validate(field);
      }
    });
    for (final field in _Field.values) {
      if (_errors[field] != null) {
        _focusNodes[field]!.requestFocus();
        return;
      }
    }
    unawaited(
      cubit.submit(
        name: _text(_Field.name),
        email: _text(_Field.email),
        phone: _normalizePhone(_text(_Field.phone)),
        password: _controllers[_Field.password]!.text,
        vehicleType: _text(_Field.vehicleType),
        plateNumber: _text(_Field.plateNumber),
      ),
    );
  }

  void _onSuccess() {
    TextInput.finishAutofillContext();
    const DashboardRoute().go(context);
    unawaited(const DriverDocumentsRoute().push<void>(context));
  }

  Widget _field({
    required _Field field,
    required String label,
    required String hint,
    required bool enabled,
    TextInputType? keyboardType,
    Iterable<String>? autofillHints,
    TextCapitalization capitalization = TextCapitalization.none,
    bool obscure = false,
    bool useTabular = false,
    Widget? suffix,
  }) {
    final isLast = field == _Field.values.last;
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: context.textStyles.labelMedium),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            key: ValueKey<String>('driver-signup-${field.name}'),
            enabled: enabled,
            controller: _controllers[field],
            focusNode: _focusNodes[field],
            keyboardType: keyboardType,
            autofillHints: autofillHints,
            textCapitalization: capitalization,
            textInputAction: isLast
                ? TextInputAction.done
                : TextInputAction.next,
            obscureText: obscure,
            autocorrect: false,
            enableSuggestions: !obscure,
            style: useTabular ? context.textStyles.bodyLarge?.tabular : null,
            onSubmitted: isLast ? (_) => _submit() : null,
            onChanged: (_) {
              if (_errors[field] != null) {
                setState(() => _errors[field] = null);
              }
            },
            decoration: InputDecoration(
              hintText: hint,
              errorText: _errors[field],
              suffixIcon: suffix,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SignUpCubit, SignUpState>(
      listener: (context, state) {
        if (state is SignUpSuccess) _onSuccess();
      },
      builder: (context, state) {
        final isLoading = state is SignUpLoading;
        return AppAuthLayout(
          title: 'Become a driver',
          description:
              'Create your account, then upload your documents for review.',
          onBack: () {
            if (!isLoading) context.pop();
          },
          children: [
            AnimatedSize(
              duration: AppMotion.resolveDuration(context, AppMotion.fast),
              curve: AppMotion.easeOut,
              alignment: Alignment.topCenter,
              child: state is SignUpFailure
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: AppErrorBanner(
                        message: state.message,
                        onRetry: _submit,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _field(
                    field: _Field.name,
                    label: 'Full name',
                    hint: 'Juan Dela Cruz',
                    enabled: !isLoading,
                    keyboardType: TextInputType.name,
                    autofillHints: const [AutofillHints.name],
                    capitalization: TextCapitalization.words,
                  ),
                  _field(
                    field: _Field.email,
                    label: 'Email',
                    hint: 'you@example.com',
                    enabled: !isLoading,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                  ),
                  _field(
                    field: _Field.phone,
                    label: 'Mobile number',
                    hint: '09171234567',
                    enabled: !isLoading,
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    useTabular: true,
                  ),
                  _field(
                    field: _Field.password,
                    label: 'Password',
                    hint: 'At least 8 characters',
                    enabled: !isLoading,
                    autofillHints: const [AutofillHints.newPassword],
                    obscure: !_isPasswordVisible,
                    suffix: IconButton(
                      tooltip: _isPasswordVisible
                          ? 'Hide password'
                          : 'Show password',
                      onPressed: isLoading
                          ? null
                          : () => setState(
                              () => _isPasswordVisible = !_isPasswordVisible,
                            ),
                      icon: Icon(
                        _isPasswordVisible
                            ? LucideIcons.eye
                            : LucideIcons.eye_off,
                        size: 18,
                      ),
                    ),
                  ),
                  _field(
                    field: _Field.vehicleType,
                    label: 'Vehicle type',
                    hint: 'e.g. Sedan, Motorcycle',
                    enabled: !isLoading,
                    capitalization: TextCapitalization.words,
                  ),
                  _field(
                    field: _Field.plateNumber,
                    label: 'Plate number',
                    hint: 'ABC 1234',
                    enabled: !isLoading,
                    capitalization: TextCapitalization.characters,
                    useTabular: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            FilledButton(
              key: const ValueKey<String>('driver-signup-submit'),
              onPressed: isLoading ? null : _submit,
              child: isLoading
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        color: context.colorScheme.primary,
                        strokeWidth: 2,
                        semanticsLabel: 'Creating account',
                      ),
                    )
                  : const Text('Create account'),
            ),
          ],
        );
      },
    );
  }
}
