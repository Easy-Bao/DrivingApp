import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/vehicle/plate_number.dart';
import 'package:driver/src/core/vehicle/plate_scan_button.dart';
import 'package:driver/src/core/vehicle/vehicle_types.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_state.dart';
import 'package:driver/src/features/profile/presentation/bloc/verification/driver_verification_cubit.dart';
import 'package:driver/src/features/profile/presentation/widgets/account_detail_row.dart';
import 'package:driver/src/features/profile/presentation/widgets/vehicle_photo_header.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

class const VehicleInformationPage({
  super.key,
  required this.verification,
  this.onBack,
  this.onVehicleChanged,
  this.onAddPhoto,
}) extends StatefulWidget {
  final DriverVerification verification;
  final VoidCallback? onBack;
  final VoidCallback? onVehicleChanged;
  final VoidCallback? onAddPhoto;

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
      setState(() => _validationError = plateNumberFormatMessage);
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
        message: 'You will need to send new vehicle papers and a new vehicle photo, and you can go online again once they are approved.',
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
      title: 'Vehicle information',
      onBack: widget.onBack ?? () => context.pop(),
      maxWidth: AppLayout.pageMaxWidth,
      child: BlocConsumer<AccountCubit, AccountState>(
        listenWhen: (previous, current) => previous.account != current.account,
        listener: (_, state) => _applyAccount(state.account),
        builder: (context, state) {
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
                  VehiclePhotoHeader(
                    vehicleType: state.account.vehicleType,
                    onAddPhoto: widget.onAddPhoto,
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  if (widget.verification.allowsDetailChanges)
                    ..._editableDetails(state)
                  else
                    ..._lockedDetails(state.account),
                ],
              );
            },
          );
        },
      ),
    );
  }

  List<Widget> _lockedDetails(AccountSnapshot account) => [
    AccountDetailRow(
      icon: AppIcons.carFront,
      leading: _VehicleTypeIcon(
        vehicleType: account.vehicleType,
        fallbackColor: context.colorScheme.onSurface,
      ),
      label: 'Vehicle type',
      value: account.vehicleType,
    ),
    const Divider(height: 1, indent: 40),
    AccountDetailRow(
      icon: AppIcons.plateNumber,
      leading: const _PlateNumberIcon(),
      label: 'Plate number',
      value: account.plateNumber,
      useTabular: true,
    ),
    if (widget.verification.isAccountVerified) ...[
      const SizedBox(height: AppSpacing.md),
      Text(
        'Your vehicle is verified and can no longer be changed.',
        style: context.textStyles.bodySmall?.copyWith(
          color: context.colorScheme.onSurfaceVariant,
          height: 1.45,
        ),
      ),
    ],
  ];

  List<Widget> _editableDetails(AccountState state) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return [
      DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.lg),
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
            const Divider(height: 1, indent: 56, endIndent: AppSpacing.lg),
            _VehicleField(
              icon: AppIcons.plateNumber,
              leading: const _PlateNumberIcon(),
              label: 'Plate number',
              hintText: 'ABC 123',
              inputFormatters: const [PlateNumberInputFormatter()],
              controller: _plateNumberController,
              readOnly: state.isSaving,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.characters,
              useTabular: true,
              trailing: PlateScanButton(
                enabled: !state.isSaving,
                onPlateFound: (plate) => _plateNumberController.text = plate,
              ),
              onSubmitted: (_) {
                if (!state.isSaving) unawaited(_submitSave());
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Text(
          'Changing your vehicle type or plate needs new vehicle papers and a new photo before you can go online again.',
          style: textStyles.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
      ),
      AnimatedSize(
        duration: AppMotion.resolveDuration(context, AppMotion.fast),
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
          key: const ValueKey<String>('driver-account-details-save'),
          onPressed: state.isSaving || !_hasChanges ? null : _submitSave,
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
              : const Text('Save changes'),
        ),
      ),
    ];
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
              child: _VehicleTypeIcon(
                vehicleType: value,
                fallbackColor: colorScheme.onSurfaceVariant,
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
                    'Vehicle type',
                    style: textStyles.labelMedium?.copyWith(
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
                  menuTitle: 'Vehicle type',
                  onChanged: onChanged,
                  style: textStyles.bodyLarge?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Vehicle type',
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
  this.leading,
  this.hintText,
  this.inputFormatters,
  this.readOnly = false,
  this.textInputAction,
  this.textCapitalization = TextCapitalization.words,
  this.useTabular = false,
  this.trailing,
  this.onSubmitted,
}) extends StatefulWidget {
  final IconData icon;
  final Widget? leading;
  final String label;
  final String? hintText;
  final List<TextInputFormatter>? inputFormatters;
  final TextEditingController controller;
  final bool readOnly;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final bool useTabular;
  final Widget? trailing;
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
            ?.copyWith(color: colorScheme.onSurface);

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
              child:
                  widget.leading ??
                  AppIcon(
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
                    inputFormatters: widget.inputFormatters,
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
          ?widget.trailing,
        ],
      ),
    );
  }
}

class const _VehicleTypeIcon({
  required this.vehicleType,
  required this.fallbackColor,
}) extends StatelessWidget {
  static const _slotSize = 24.0;

  final String? vehicleType;
  final Color fallbackColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _slotSize,
      child: Center(
        child:
            AppVehiclePicture.of(vehicleType, width: _slotSize) ??
            AppIcon(AppIcons.carFront, size: 18, color: fallbackColor),
      ),
    );
  }
}

class const _PlateNumberIcon() extends StatelessWidget {
  static const _asset = 'assets/vehicle/plate-number-icon.svg';
  static const _iconSize = 24.0;

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(
      child: SvgPicture(
        _CachedVehicleSvgLoader(_asset),
        width: _iconSize,
        height: _iconSize,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        renderingStrategy: RenderingStrategy.raster,
      ),
    );
  }
}

class const _CachedVehicleSvgLoader(super.asset) extends AssetBytesLoader {
  @override
  Future<ByteData> loadBytes(BuildContext? context) =>
      svg.cache.putIfAbsent(cacheKey(context), () => super.loadBytes(context));
}
