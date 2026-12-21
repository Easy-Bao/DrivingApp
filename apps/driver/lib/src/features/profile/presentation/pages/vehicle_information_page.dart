import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/vehicle/vehicle_types.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class const VehicleInformationPage({
  super.key,
  this.onBack,
  this.onVehicleChanged,
}) extends StatefulWidget {
  final VoidCallback? onBack;
  final VoidCallback? onVehicleChanged;

  @override
  State<VehicleInformationPage> createState() => _VehicleInformationPageState();
}

class _VehicleInformationPageState extends State<VehicleInformationPage> {
  final _plateNumberController = TextEditingController();
  String? _vehicleType;
  String? _initialVehicleType;
  String _initialPlateNumber = '';
  String? _validationError;

  bool get _hasChanges =>
      _vehicleType != _initialVehicleType ||
      _plateNumberController.text.trim() != _initialPlateNumber;

  @override
  void initState() {
    super.initState();
    _applyAccount(BlocProvider.of<AccountCubit>(context).state.account);
    _plateNumberController.addListener(_handleFieldChanged);
  }

  @override
  void dispose() {
    _plateNumberController.removeListener(_handleFieldChanged);
    _plateNumberController.dispose();
    super.dispose();
  }

  void _handleFieldChanged() {
    if (!mounted) return;
    final cubit = BlocProvider.of<AccountCubit>(context);
    if (cubit.state.errorMessage != null) {
      cubit.dismissError();
    }
    setState(() => _validationError = null);
  }

  void _applyAccount(AccountSnapshot account) {
    // A background refresh must not replace what the driver is typing.
    final keepEdits = _hasChanges;
    _initialVehicleType = matchDriverVehicleType(account.vehicleType);
    _initialPlateNumber = account.plateNumber.trim();
    if (keepEdits) return;
    _vehicleType = _initialVehicleType;
    _plateNumberController.text = account.plateNumber;
  }

  Future<void> _submitSave() async {
    final vehicleType = _vehicleType;
    final plateNumber = _plateNumberController.text.trim();
    if (vehicleType == null) {
      setState(() => _validationError = 'Choose your vehicle type.');
      return;
    }
    if (plateNumber.isEmpty) {
      setState(() => _validationError = 'Enter your plate number.');
      return;
    }
    if (!isValidPlateNumber(plateNumber)) {
      setState(
        () => _validationError =
            'Enter the plate number as shown on your vehicle.',
      );
      return;
    }
    if (!_hasChanges) return;
    final vehicleChanged =
        vehicleType != _initialVehicleType ||
        plateNumber != _initialPlateNumber;
    if (vehicleChanged) {
      final confirmed = await showAppConfirmDialog(
        context,
        title: 'Change your vehicle?',
        message: 'You will need to upload new vehicle papers, and you can go online again once they are approved.',
        confirmLabel: 'Change vehicle',
        cancelLabel: 'Cancel',
      );
      if (!confirmed || !mounted) return;
    }

    final cubit = BlocProvider.of<AccountCubit>(context);
    final currentAccount = cubit.state.account;
    final success = await cubit.updateAccount(
      name: currentAccount.name,
      vehicleType: vehicleType,
      plateNumber: plateNumber,
    );
    if (!mounted || !context.mounted) return;
    if (success && vehicleChanged && widget.onVehicleChanged != null) {
      widget.onVehicleChanged!();
      return;
    }
    if (success) {
      final onBack = widget.onBack;
      if (onBack != null) {
        onBack();
      } else {
        context.pop<bool>(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppSecondaryPage(
      title: 'Vehicle Information',
      onBack: widget.onBack ?? () => context.pop(),
      maxWidth: AppLayout.pageMaxWidth,
      child: BlocConsumer<AccountCubit, AccountState>(
        listenWhen: (previous, current) => previous.account != current.account,
        listener: (_, state) => _applyAccount(state.account),
        builder: (context, state) {
          final colorScheme = context.colorScheme;
          final textStyles = context.textStyles;

          return LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth < 360
                  ? AppLayout.pagePadding
                  : AppLayout.pagePaddingWide;
              return ListView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  AppSpacing.xl,
                  horizontalPadding,
                  AppSpacing.xxxl,
                ),
                children: [
                  Column(
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerLowest,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: AppIcon(
                            AppIcons.carFront,
                            size: 28,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Your registered service vehicle',
                        textAlign: TextAlign.center,
                        style: textStyles.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _VehicleTypeField(
                          value: _vehicleType,
                          onChanged: state.isSaving
                              ? null
                              : (value) {
                                  _vehicleType = value;
                                  _handleFieldChanged();
                                },
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 52,
                          endIndent: AppSpacing.lg,
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.65,
                          ),
                        ),
                        _VehicleField(
                          icon: AppIcons.hash,
                          label: 'Plate Number',
                          hintText: 'e.g. ABC-1234',
                          controller: _plateNumberController,
                          readOnly: state.isSaving,
                          textInputAction: TextInputAction.done,
                          textCapitalization: TextCapitalization.characters,
                          useTabular: true,
                          onSubmitted: (_) {
                            if (!state.isSaving) unawaited(_submitSave());
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    child: Text(
                      'Changing your vehicle type or plate needs new vehicle papers before you can go online again.',
                      style: textStyles.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: AppMotion.resolveDuration(
                      context,
                      AppMotion.fast,
                    ),
                    curve: AppMotion.easeOut,
                    alignment: Alignment.topLeft,
                    child: (_validationError ?? state.errorMessage) != null
                        ? Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.md),
                            child: Semantics(
                              liveRegion: true,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: ExcludeSemantics(
                                      child: AppIcon(
                                        AppIcons.alertCircle,
                                        size: 15,
                                        color: colorScheme.error,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      (_validationError ?? state.errorMessage)!,
                                      style: textStyles.bodySmall?.copyWith(
                                        color: colorScheme.error,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  SizedBox(
                    height: AppSize.controlHeight,
                    width: double.infinity,
                    child: FilledButton(
                      key: const ValueKey<String>(
                        'driver-account-details-save',
                      ),
                      onPressed: state.isSaving || !_hasChanges
                          ? null
                          : _submitSave,
                      style: AppQuietInteraction.filledButtonStyle(context),
                      child: state.isSaving
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colorScheme.primary,
                                semanticsLabel: 'Saving vehicle information',
                              ),
                            )
                          : const Text('Save Changes'),
                    ),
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

class const _VehicleTypeField({required this.value, required this.onChanged})
    extends StatelessWidget {
  final String? value;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: ExcludeSemantics(
              child: AppIcon(
                AppIcons.carFront,
                size: 18,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Text(
                    'Vehicle Type',
                    style: textStyles.labelMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppSelectField<String>.anchored(
                  key: const ValueKey<String>(
                    'driver-account-field-Vehicle Type',
                  ),
                  value: value,
                  menuTitle: 'Vehicle Type',
                  onChanged: onChanged,
                  style: textStyles.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Vehicle Type',
                    floatingLabelBehavior: FloatingLabelBehavior.never,
                    isDense: true,
                    filled: false,
                    hintText: 'Choose your vehicle',
                    hintStyle: textStyles.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    suffixIcon: AppIcon(
                      AppIcons.chevronDown,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    suffixIconConstraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                  ),
                  options: [
                    for (final type in driverVehicleTypes)
                      AppSelectOption<String>(value: type, label: type),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _VehicleField({
  required this.icon,
  required this.label,
  required this.controller,
  this.hintText,
  this.readOnly = false,
  this.textInputAction,
  this.textCapitalization = TextCapitalization.words,
  this.useTabular = false,
  this.onSubmitted,
}) extends StatefulWidget {
  final IconData icon;
  final String label;
  final String? hintText;
  final TextEditingController controller;
  final bool readOnly;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final bool useTabular;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_VehicleField> createState() => _VehicleFieldState();
}

class _VehicleFieldState extends State<_VehicleField> {
  final _focusNode = FocusNode();
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted || _hasFocus == _focusNode.hasFocus) return;
    setState(() => _hasFocus = _focusNode.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final valueStyle =
        (widget.useTabular
                ? textStyles.bodyLarge?.tabular
                : textStyles.bodyLarge)
            ?.copyWith(
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            );

    return AnimatedContainer(
      duration: AppMotion.resolveDuration(context, AppMotion.fast),
      curve: AppMotion.easeOut,
      decoration: BoxDecoration(
        color: _hasFocus
            ? colorScheme.primary.withValues(alpha: 0.03)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: ExcludeSemantics(
              child: AppIcon(
                widget.icon,
                size: 18,
                color: _hasFocus
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Text(
                    widget.label,
                    style: textStyles.labelMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: _hasFocus
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Semantics(
                  label: widget.label,
                  textField: true,
                  child: TextField(
                    key: ValueKey<String>(
                      'driver-account-field-${widget.label}',
                    ),
                    focusNode: _focusNode,
                    controller: widget.controller,
                    readOnly: widget.readOnly,
                    showCursor: !widget.readOnly,
                    textInputAction: widget.textInputAction,
                    textCapitalization: widget.textCapitalization,
                    onSubmitted: widget.onSubmitted,
                    style: valueStyle,
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      hintText: widget.hintText,
                      hintStyle: textStyles.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
