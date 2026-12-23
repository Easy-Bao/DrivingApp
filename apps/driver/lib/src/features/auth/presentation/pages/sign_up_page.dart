import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/vehicle/plate_number.dart';
import 'package:driver/src/core/vehicle/plate_scan_button.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:driver/src/features/auth/domain/validators/phone_number_validator.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_up/sign_up_cubit.dart';
import 'package:driver/src/features/auth/presentation/validation/auth_form_validator.dart';
import 'package:driver/src/features/auth/presentation/widgets/password_checklist.dart';
import 'package:driver/src/features/auth/presentation/widgets/vehicle_type_choice.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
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

enum _Step {
  about('About you', AppIcons.account, [_Field.name, _Field.phone]),
  signIn('Sign-in', AppIcons.lock, [_Field.email, _Field.password]),
  vehicle('Vehicle', AppIcons.tuktuk, [_Field.vehicleType, _Field.plateNumber]);

  const _Step(this.label, this.icon, this.fields);

  final String label;
  final IconData icon;

  final List<_Field> fields;
}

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
  final Map<_Field, String?> _errors = {};
  String? _vehicleType;
  String? _submissionError;
  bool _isPasswordVisible = false;
  int _stepIndex = 0;

  late final List<_Step> _steps = widget.googleDraft == null
      ? _Step.values
      : const [_Step.about, _Step.vehicle];

  _Step get _step => _steps[_stepIndex];
  bool get _isFirstStep => _stepIndex == 0;
  bool get _isLastStep => _stepIndex == _steps.length - 1;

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

  void _usePlate(String plate) {
    _controllers[_Field.plateNumber]!.text = plate;
    setState(() {
      _errors[_Field.plateNumber] = null;
      _submissionError = null;
    });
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

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      const SignInRoute().go(context);
    }
  }

  void _goBack() {
    if (_isFirstStep) {
      _leave();
    } else {
      _showStep(_stepIndex - 1);
    }
  }

  void _showStep(int index) {
    FocusScope.of(context).unfocus();
    setState(() {
      _stepIndex = index;
      _submissionError = null;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  String _text(_Field field) => field == _Field.vehicleType
      ? _vehicleType ?? ''
      : _controllers[field]!.text.trim();

  String get _password => _controllers[_Field.password]!.text;

  List<String> get _personalDetails => [
    _text(_Field.name),
    _text(_Field.email),
    normalizePhMobileNumber(_text(_Field.phone)),
  ];

  String? _validate(_Field field) {
    final value = _text(field);
    return switch (field) {
      _Field.name => authFormValidator.name(value),
      _Field.email => authFormValidator.email(value),
      _Field.phone => authFormValidator.phone(value),
      _Field.password => authFormValidator.newPassword(
        _password,
        personal: _personalDetails,
      ),
      _Field.vehicleType => authFormValidator.vehicleType(value),
      _Field.plateNumber => authFormValidator.plateNumber(value),
    };
  }

  void _continue() {
    if (BlocProvider.of<SignUpCubit>(context).state is SignUpLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submissionError = null;
      for (final field in _step.fields) {
        _errors[field] = _validate(field);
      }
    });
    for (final field in _step.fields) {
      if (_errors[field] != null) {
        _focusField(field);
        return;
      }
    }
    if (_isLastStep) {
      _createAccount();
    } else {
      _showStep(_stepIndex + 1);
    }
  }

  void _createAccount() {
    final cubit = BlocProvider.of<SignUpCubit>(context);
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
        password: _password,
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

  void _onFieldChanged(_Field field) {
    if (field != _Field.password &&
        _errors[field] == null &&
        _submissionError == null) {
      return;
    }
    setState(() {
      _errors[field] = null;
      _submissionError = null;
    });
  }

  Widget _labeled(_Field field, String label, Widget child) {
    return Padding(
      key: _fieldKeys[field],
      padding: EdgeInsets.only(
        bottom: field == _step.fields.last ? 0 : AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(label, style: context.textStyles.labelMedium),
          ),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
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
    final isLast = _Step.values.any((step) => step.fields.last == field);
    return _labeled(
      field,
      label,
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
          textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
          obscureText: obscure,
          autocorrect: false,
          enableSuggestions: !obscure,
          style: useTabular ? context.textStyles.bodyLarge?.tabular : null,
          onSubmitted: isLast ? (_) => _continue() : null,
          onChanged: (_) => _onFieldChanged(field),
          decoration: InputDecoration(
            hintText: hint,
            errorText: _errors[field],
            errorMaxLines: 2,
            helperText: helper,
            helperMaxLines: 2,
            suffixIcon: suffix,
          ),
        ),
      ),
    );
  }

  List<Widget> _aboutFields({required bool enabled}) => [
    _field(
      field: _Field.name,
      label: 'Full name',
      hint: 'Juan D. Cruz',
      helper: 'Include your middle initial, as shown on your driver’s license.',
      enabled: enabled,
      keyboardType: TextInputType.name,
      autofillHints: const [AutofillHints.name],
      capitalization: TextCapitalization.words,
      inputFormatters: [
        LengthLimitingTextInputFormatter(AuthFormValidator.maximumNameLength),
      ],
    ),
    _field(
      field: _Field.phone,
      label: 'Mobile number',
      hint: '09171234567',
      enabled: enabled,
      keyboardType: TextInputType.phone,
      autofillHints: const [AutofillHints.telephoneNumberNational],
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(12),
      ],
      useTabular: true,
    ),
  ];

  List<Widget> _signInFields({required bool enabled}) => [
    _field(
      field: _Field.email,
      label: 'Email',
      hint: 'you@example.com',
      enabled: enabled,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      inputFormatters: [
        LengthLimitingTextInputFormatter(AuthFormValidator.maximumEmailLength),
      ],
    ),
    _field(
      field: _Field.password,
      label: 'Password',
      hint: 'Create a password',
      enabled: enabled,
      autofillHints: const [AutofillHints.newPassword],
      obscure: !_isPasswordVisible,
      suffix: IconButton(
        tooltip: _isPasswordVisible ? 'Hide password' : 'Show password',
        onPressed: enabled
            ? () => setState(() => _isPasswordVisible = !_isPasswordVisible)
            : null,
        icon: AppIcon(
          _isPasswordVisible ? AppIcons.eye : AppIcons.eyeOff,
          size: 18,
        ),
      ),
    ),
    const SizedBox(height: AppSpacing.md),
    PasswordChecklist(
      isLongEnough: _password.length >= AuthFormValidator.minimumPasswordLength,
      isHardToGuess:
          _password.isNotEmpty &&
          !isGuessablePassword(_password, personal: _personalDetails),
    ),
  ];

  List<Widget> _vehicleFields({required bool enabled}) => [
    _labeled(
      _Field.vehicleType,
      'Vehicle type',
      VehicleTypeChoice(
        selected: _vehicleType,
        errorText: _errors[_Field.vehicleType],
        focusNode: _focusNodes[_Field.vehicleType],
        onSelected: enabled
            ? (type) => setState(() {
                _vehicleType = type;
                _errors[_Field.vehicleType] = null;
                _submissionError = null;
              })
            : null,
      ),
    ),
    _field(
      field: _Field.plateNumber,
      label: 'Plate number',
      hint: 'ABC 123',
      helper: plateNumberFormatMessage,
      enabled: enabled,
      capitalization: TextCapitalization.characters,
      inputFormatters: const [PlateNumberInputFormatter()],
      useTabular: true,
      suffix: PlateScanButton.isSupported
          ? PlateScanButton(enabled: enabled, onPlateFound: _usePlate)
          : null,
    ),
  ];

  (String, String) get _heading => switch (_step) {
    _Step.about when widget.googleDraft == null => (
      'Become a driver',
      'Start with 100 welcome credits. You’ll need your driver’s license, '
          'vehicle papers, a vehicle photo and a face photo.',
    ),
    _Step.about => (
      'Finish your driver account',
      'You’ll need your driver’s license, vehicle papers, a vehicle photo '
          'and a face photo.',
    ),
    _Step.signIn => (
      'Set up your sign-in',
      'We’ll send a code to your email to confirm it’s yours.',
    ),
    _Step.vehicle => (
      'Add your vehicle',
      'Passengers use these details to find you.',
    ),
  };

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
        final (title, description) = _heading;
        return PopScope(
          canPop: !isLoading && _isFirstStep,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !isLoading) _goBack();
          },
          child: AppAuthLayout(
            scrollController: _scrollController,
            progress: AppStepIndicator(
              currentIndex: _stepIndex,
              steps: [
                for (final step in _steps) (label: step.label, icon: step.icon),
              ],
            ),
            title: title,
            description: description,
            onBack: () {
              if (!isLoading) _goBack();
            },
            footer: _isLastStep
                ? _legalFooter(context, enabled: !isLoading)
                : null,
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
                    for (final step in _steps)
                      Visibility(
                        key: ValueKey<_Step>(step),
                        visible: step == _step,
                        maintainState: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: switch (step) {
                            _Step.about => _aboutFields(enabled: !isLoading),
                            _Step.signIn => _signInFields(enabled: !isLoading),
                            _Step.vehicle => _vehicleFields(
                              enabled: !isLoading,
                            ),
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              FilledButton(
                key: const ValueKey<String>('driver-signup-submit'),
                onPressed: isLoading ? null : _continue,
                child: isLoading
                    ? SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          color: context.colorScheme.onSurfaceVariant,
                          strokeWidth: 2,
                          semanticsLabel: 'Creating account',
                        ),
                      )
                    : Text(_isLastStep ? 'Create account' : 'Continue'),
              ),
              if (_isFirstStep) ...[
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
                      onPressed: isLoading ? null : _leave,
                      child: const Text('Sign in'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
