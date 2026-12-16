import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:material_ui/material_ui.dart';

class const DocumentPhotoPreview({
  super.key,
  required this.bytes,
  required this.isUploading,
  required this.onChoosePhoto,
  required this.guidance,
}) extends StatelessWidget {
  final String guidance;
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
        enabled: !isUploading,
        label: 'No photo selected. Take a photo',
        excludeSemantics: true,
        child: InkWell(
          onTap: isUploading ? null : onChoosePhoto,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          overlayColor: AppQuietInteraction.focusOverlay(colorScheme.primary),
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
                    child: AppIcon(
                      AppIcons.camera,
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
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  guidance,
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
    return Semantics(
      image: true,
      label: 'Selected photo preview',
      child: Container(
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
    DriverDocumentType.facePhoto => 'driver-document-type-face-photo',
  };

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final animationDuration = AppMotion.resolveDuration(
      context,
      AppMotion.fast,
    );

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
      enabled: onTap != null,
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
        overlayColor: AppQuietInteraction.focusOverlay(colorScheme.primary),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: AnimatedContainer(
          duration: duration,
          curve: AppMotion.easeOut,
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
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                status.label,
                style: context.textStyles.labelMedium?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const DocumentStatusNotice({super.key, required this.document})
    extends StatelessWidget {
  final DriverDocument? document;

  @override
  Widget build(BuildContext context) {
    final doc = document;
    if (doc == null || doc.status == DriverDocumentStatus.missing) {
      return const SizedBox.shrink();
    }
    final colors = context.colorScheme;
    final semantic = context.semanticColors;
    final textStyles = context.textStyles;

    final String title;
    final String body;
    final Color background;
    final Color foreground;
    final Color border;
    final IconData icon;

    switch (doc.status) {
      case DriverDocumentStatus.rejected:
        title = 'Action needed';
        body = doc.rejectionReason.isNotEmpty
            ? doc.rejectionReason
            : 'Please upload a clearer photo so we can approve this document.';
        background = colors.errorContainer;
        foreground = colors.onErrorContainer;
        border = colors.error.withValues(alpha: 0.35);
        icon = AppIcons.alertCircle;
      case DriverDocumentStatus.pending:
        title = 'Under review';
        body =
            'We received your ${doc.type.label.toLowerCase()}. Uploading a new photo replaces this submission.';
        background = colors.surfaceContainerLowest;
        foreground = colors.onSurface;
        border = colors.outlineVariant;
        icon = AppIcons.clock;
      case DriverDocumentStatus.approved:
        final daysLeft = doc.daysUntilExpiry();
        if (daysLeft != null && daysLeft < 0) {
          title = 'Document expired';
          body =
              'Expired on ${doc.expiresOn}. Upload a renewed copy to keep driving without interruption.';
          background = colors.errorContainer;
          foreground = colors.onErrorContainer;
          border = colors.error.withValues(alpha: 0.35);
          icon = AppIcons.alertCircle;
        } else if (daysLeft != null && daysLeft <= 14) {
          title = 'Expiring soon';
          body =
              'Expires on ${doc.expiresOn}. Upload a renewed copy before it expires.';
          background = semantic.warningContainer;
          foreground = semantic.onWarningContainer;
          border = semantic.warning.withValues(alpha: 0.35);
          icon = AppIcons.alertCircle;
        } else {
          title = doc.expiresOn != null
              ? 'Expires ${doc.expiresOn}'
              : 'Verified';
          body =
              'Your ${doc.type.label.toLowerCase()} is approved. You can upload a new copy whenever it is renewed.';
          background = semantic.successContainer;
          foreground = semantic.onSuccessContainer;
          border = semantic.success.withValues(alpha: 0.3);
          icon = AppIcons.checkCircle;
        }
      case DriverDocumentStatus.missing:
        return const SizedBox.shrink();
    }

    return Semantics(
      container: true,
      liveRegion: doc.status == DriverDocumentStatus.rejected,
      child: Container(
        key: const ValueKey<String>('driver-document-status-notice'),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: AppIcon(icon, size: 18, color: foreground),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textStyles.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    body,
                    style: textStyles.bodySmall?.copyWith(
                      color: foreground,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
