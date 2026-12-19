import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/vehicle/vehicle_types.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:driver/src/features/auth/domain/validators/phone_number_validator.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_up/sign_up_cubit.dart';
import 'package:driver/src/features/auth/presentation/validation/auth_form_validator.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class const SignUpPage({super.key, required this.cubit, this.googleDraft})
    extends StatelessWidget {
  final SignUpCubit cubit;
  final GoogleSignUpDraft? googleDraft;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SignUpCubit>(
      create: (_) => cubit,
      child: _SignUpForm(googleDraft: googleDraft),
    );
  }
}

class const _SignUpForm({this.googleDraft}) extends StatefulWidget {
  final GoogleSignUpDraft? googleDraft;

  @override
  State<_SignUpForm> createState() => _SignUpFormState();
}

enum _Field { name, phone, email, password, vehicleType, plateNumber }

class _SignUpFormState extends State<_SignUpForm> {
  final ScrollController _scrollController = ScrollController();
  final Map<_Field, TextEditingController> _controllers = {
    for (final field in _Field.values)
      if (field != _Field.vehicleType) field: TextEditingController(),
  };
  final Map<_Field, FocusNode> _focusNodes = {
    for (final field in _Field.values) field: FocusNode(),
  };
  final Map<_Field, GlobalKey> _fieldKeys = {
    for (final field in _Field.values) field: GlobalKey(),
  };
  String? _vehicleType;
  final Map<_Field, String?> _errors = {};
  String? _submissionError;
  bool _isPasswordVisible = false;

  late final List<_Field> _fields = widget.googleDraft == null
      ? _Field.values
      : const [
          _Field.name,
          _Field.phone,
          _Field.vehicleType,
          _Field.plateNumber,
        ];

  @override
  void initState() {
    super.initState();
    final draft = widget.googleDraft;
    if (draft != null) {
      _controllers[_Field.name]!.text = draft.name;
      _controllers[_Field.email]!.text = draft.email;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    unawaited(
      _scrollController.animateTo(
        0,
        duration: AppMotion.resolveDuration(context, AppMotion.fast),
        curve: AppMotion.easeOut,
      ),
    );
  }

  void _focusField(_Field field) {
    _focusNodes[field]?.requestFocus();
    final fieldContext = _fieldKeys[field]?.currentContext;
    if (fieldContext != null) {
      unawaited(
        Scrollable.ensureVisible(
          fieldContext,
          duration: AppMotion.resolveDuration(context, AppMotion.fast),
          curve: AppMotion.easeOut,
          alignment: 0.2,
        ),
      );
    }
  }

  void _navigateBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      const SignInRoute().go(context);
    }
  }

  String _text(_Field field) => field == _Field.vehicleType
      ? _vehicleType ?? ''
      : _controllers[field]!.text.trim();

  String? _validate(_Field field) {
    final value = _text(field);
    return switch (field) {
      _Field.name => authFormValidator.name(value),
      _Field.email => authFormValidator.email(value),
      _Field.phone => authFormValidator.phone(value),
      _Field.password => authFormValidator.newPassword(
        _controllers[_Field.password]!.text,
      ),
      _Field.vehicleType => authFormValidator.vehicleType(value),
      _Field.plateNumber => authFormValidator.plateNumber(value),
    };
  }

  void _submit() {
    final cubit = BlocProvider.of<SignUpCubit>(context);
    if (cubit.state is SignUpLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submissionError = null;
      for (final field in _fields) {
        _errors[field] = _validate(field);
      }
    });
    for (final field in _fields) {
      if (_errors[field] != null) {
        _focusField(field);
        return;
      }
    }
    final draft = widget.googleDraft;
    if (draft != null) {
      unawaited(
        cubit.submitGoogle(
          draft: draft,
          name: _text(_Field.name),
          phone: _text(_Field.phone),
          vehicleType: _text(_Field.vehicleType),
          plateNumber: _text(_Field.plateNumber),
        ),
      );
      return;
    }
    unawaited(
      cubit.submit(
        name: _text(_Field.name),
        email: _text(_Field.email),
        phone: normalizePhMobileNumber(_text(_Field.phone)),
        password: _controllers[_Field.password]!.text,
        vehicleType: _text(_Field.vehicleType),
        plateNumber: _text(_Field.plateNumber),
      ),
    );
  }

  void _onSuccess() {
    TextInput.finishAutofillContext();
    unawaited(HapticFeedback.lightImpact());
    const DriverVerificationRoute().go(context);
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
    List<TextInputFormatter>? inputFormatters,
    String? helper,
    Widget? suffix,
  }) {
    final isLast = field == _fields.last;
    return Padding(
      key: _fieldKeys[field],
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(label, style: context.textStyles.labelMedium),
          ),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            label: label,
            textField: true,
            child: TextField(
              key: ValueKey<String>('driver-signup-${field.name}'),
              enabled: enabled,
              controller: _controllers[field],
              focusNode: _focusNodes[field],
              keyboardType: keyboardType,
              autofillHints: autofillHints,
              inputFormatters: inputFormatters,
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
                if (_errors[field] != null || _submissionError != null) {
                  setState(() {
                    _errors[field] = null;
                    _submissionError = null;
                  });
                }
              },
              decoration: InputDecoration(
                hintText: hint,
                errorText: _errors[field],
                helperText: helper,
                helperMaxLines: 2,
                suffixIcon: suffix,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vehicleTypeField({required bool enabled}) {
    return Padding(
      key: _fieldKeys[_Field.vehicleType],
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text('Vehicle type', style: context.textStyles.labelMedium),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSelectField<String>.anchored(
            key: const ValueKey<String>('driver-signup-vehicleType'),
            focusNode: _focusNodes[_Field.vehicleType],
            value: _vehicleType,
            menuTitle: 'Vehicle type',
            decoration: InputDecoration(
              hintText: 'Choose your vehicle',
              errorText: _errors[_Field.vehicleType],
            ),
            options: [
              for (final type in driverVehicleTypes)
                AppSelectOption<String>(value: type, label: type),
            ],
            onChanged: enabled
                ? (value) => setState(() {
                    _vehicleType = value;
                    _errors[_Field.vehicleType] = null;
                    _submissionError = null;
                  })
                : null,
          ),
        ],
      ),
    );
  }

  Widget _legalFooter(BuildContext context, {required bool enabled}) {
    final linkStyle = AppQuietInteraction.textButtonStyle(context.colorScheme)
        .copyWith(
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          ),
          minimumSize: const WidgetStatePropertyAll(
            Size(0, AppSize.minimumTouchTarget),
          ),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: WidgetStatePropertyAll(
            context.colorScheme.onSurfaceVariant,
          ),
          textStyle: WidgetStatePropertyAll(
            context.textStyles.bodySmall?.copyWith(
              decoration: TextDecoration.underline,
            ),
          ),
        );
    final mutedStyle = context.textStyles.bodySmall?.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'By creating an account, you agree to the EasyRide',
          style: mutedStyle,
        ),
        TextButton(
          key: const ValueKey<String>('driver-signup-terms'),
          style: linkStyle,
          onPressed: enabled
              ? () => unawaited(
                  const DriverTermsOfServiceRoute().push<void>(context),
                )
              : null,
          child: const Text('Terms of Service'),
        ),
        Text('and', style: mutedStyle),
        TextButton(
          key: const ValueKey<String>('driver-signup-privacy'),
          style: linkStyle,
          onPressed: enabled
              ? () => unawaited(
                  const DriverPrivacyPolicyRoute().push<void>(context),
                )
              : null,
          child: const Text('Privacy Policy'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SignUpCubit, SignUpState>(
      listener: (context, state) {
        if (state is SignUpSuccess) {
          _onSuccess();
        } else if (state is SignUpNeedsVerification) {
          unawaited(
            VerifyEmailRoute($extra: VerifyEmailRouteExtra(email: state.email))
                .push<void>(context),
          );
        } else if (state is SignUpFailure) {
          setState(() => _submissionError = state.message);
          _scrollToTop();
        }
      },
      builder: (context, state) {
        final isLoading = state is SignUpLoading;
        return PopScope(
          canPop: !isLoading,
          child: AppAuthLayout(
            scrollController: _scrollController,
            title: widget.googleDraft == null
                ? 'Become a driver'
                : 'Finish your driver account',
            description: widget.googleDraft == null
                ? 'Start with 100 welcome credits. Create your account, then '
                      'upload your driver license, vehicle papers and face photo.'
                : 'Add your mobile number and vehicle. Then upload your '
                      'driver license, vehicle papers and face photo.',
            onBack: () {
              if (!isLoading) _navigateBack();
            },
            footer: _legalFooter(context, enabled: !isLoading),
            children: [
              AnimatedSize(
                duration: AppMotion.resolveDuration(context, AppMotion.fast),
                curve: AppMotion.easeOut,
                alignment: Alignment.topCenter,
                child: _submissionError != null
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        child: AppErrorBanner(
                          message: _submissionError!,
                          onDismiss: () =>
                              setState(() => _submissionError = null),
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
                      helper: 'Match the name on your driver’s license.',
                      enabled: !isLoading,
                      keyboardType: TextInputType.name,
                      autofillHints: const [AutofillHints.name],
                      capitalization: TextCapitalization.words,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(
                          AuthFormValidator.maximumNameLength,
                        ),
                      ],
                    ),
                    _field(
                      field: _Field.phone,
                      label: 'Mobile number',
                      hint: '09171234567',
                      enabled: !isLoading,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [
                        AutofillHints.telephoneNumberNational,
                      ],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(12),
                      ],
                      useTabular: true,
                    ),
                    if (widget.googleDraft == null) ...[
                      _field(
                        field: _Field.email,
                        label: 'Email',
                        hint: 'you@example.com',
                        enabled: !isLoading,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(
                            AuthFormValidator.maximumEmailLength,
                          ),
                        ],
                      ),
                      _field(
                        field: _Field.password,
                        label: 'Password',
                        hint: 'Create a password',
                        helper: 'Use at least 8 characters.',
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
                                  () =>
                                      _isPasswordVisible = !_isPasswordVisible,
                                ),
                          icon: AppIcon(
                            _isPasswordVisible ? AppIcons.eye : AppIcons.eyeOff,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                    _vehicleTypeField(enabled: !isLoading),
                    _field(
                      field: _Field.plateNumber,
                      label: 'Plate number',
                      hint: 'ABC 1234',
                      enabled: !isLoading,
                      capitalization: TextCapitalization.characters,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(
                          AuthFormValidator.maximumPlateNumberLength,
                        ),
                      ],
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
                          color: context.colorScheme.onSurfaceVariant,
                          strokeWidth: 2,
                          semanticsLabel: 'Creating account',
                        ),
                      )
                    : const Text('Create account'),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Already have an account?',
                    style: context.textStyles.bodySmall?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TextButton(
                    key: const ValueKey<String>('driver-signup-sign-in'),
                    onPressed: isLoading ? null : _navigateBack,
                    child: const Text('Sign in'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
