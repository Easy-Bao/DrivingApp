import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

class const DocumentPhotoPreview({
  super.key,
  required this.bytes,
  required this.isUploading,
  required this.onChoosePhoto,
}) extends StatelessWidget {
  final Uint8List? bytes;
  final bool isUploading;
  final VoidCallback onChoosePhoto;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final imageBytes = bytes;

    if (imageBytes == null) {
      return Semantics(
        button: true,
        label: 'No photo selected. Take a photo',
        child: InkWell(
          onTap: isUploading ? null : onChoosePhoto,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return colorScheme.primary.withValues(alpha: 0.12);
            }
            return Colors.transparent;
          }),
          child: Container(
            key: const ValueKey('driver-document-empty-preview'),
            constraints: const BoxConstraints(minHeight: 184),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.xl,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      LucideIcons.camera,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'No photo selected',
                  style: textStyles.titleSmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Use good lighting so all edges and text stay legible.',
                  textAlign: TextAlign.center,
                  style: textStyles.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final cacheWidth = (560 * MediaQuery.devicePixelRatioOf(context)).round();
    return Container(
      key: const ValueKey('driver-document-photo-preview'),
      height: 184,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.memory(
        imageBytes,
        height: 184,
        width: double.infinity,
        cacheWidth: cacheWidth > 0 ? cacheWidth : null,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Center(
          child: Text(
            'Preview unavailable',
            style: textStyles.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class const DocumentTypeSelector({
  super.key,
  required this.selected,
  required this.summary,
  required this.enabled,
  required this.onSelected,
}) extends StatelessWidget {
  final DriverDocumentType selected;
  final DriverDocumentSummary summary;
  final bool enabled;
  final ValueChanged<DriverDocumentType> onSelected;

  static String keyFor(DriverDocumentType type) => switch (type) {
    DriverDocumentType.driverLicense => 'driver-document-type-license',
    DriverDocumentType.vehicleRegistration =>
      'driver-document-type-registration',
    DriverDocumentType.vehicleInsurance => 'driver-document-type-insurance',
    DriverDocumentType.governmentId => 'driver-document-type-government-id',
  };

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final animationDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final type in DriverDocumentType.values)
            _DocumentTypeOption(
              key: ValueKey<String>(keyFor(type)),
              label: type.label,
              status: summary.statusOf(type),
              isSelected: selected == type,
              duration: animationDuration,
              onTap: enabled ? () => onSelected(type) : null,
            ),
        ],
      ),
    );
  }
}

class const _DocumentTypeOption({
  super.key,
  required this.label,
  required this.status,
  required this.isSelected,
  required this.duration,
  required this.onTap,
}) extends StatelessWidget {
  final String label;
  final DriverDocumentStatus status;
  final bool isSelected;
  final Duration duration;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final statusColor = switch (status) {
      DriverDocumentStatus.approved => semantic.success,
      DriverDocumentStatus.rejected => colorScheme.error,
      DriverDocumentStatus.pending => semantic.info,
      DriverDocumentStatus.missing => colorScheme.onSurfaceVariant,
    };

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label, ${status.label}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.focused)) {
            return colorScheme.primary.withValues(alpha: 0.12);
          }
          return Colors.transparent;
        }),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(
            minHeight: AppSize.minimumTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? colorScheme.primary.withValues(alpha: 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: isSelected ? colorScheme.primary : Colors.transparent,
            ),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                label,
                style: context.textStyles.labelLarge?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
              Text(
                status.label,
                style: context.textStyles.labelMedium?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
