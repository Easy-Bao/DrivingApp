import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:material_ui/material_ui.dart';

class const DocumentChecklist({
  super.key,
  required this.summary,
  required this.onOpen,
}) extends StatelessWidget {
  final DriverDocumentSummary summary;
  final ValueChanged<DriverDocumentType>? onOpen;

  static String keyFor(DriverDocumentType type) => switch (type) {
    DriverDocumentType.driverLicense => 'driver-document-type-license',
    DriverDocumentType.vehicleRegistration =>
      'driver-document-type-registration',
    DriverDocumentType.vehiclePhoto => 'driver-document-type-vehicle-photo',
    DriverDocumentType.facePhoto => 'driver-document-type-face-photo',
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, type) in DriverDocumentType.values.indexed) ...[
        if (index > 0) const Divider(height: 1, indent: 60),
        _DocumentRow(
          key: ValueKey<String>(keyFor(type)),
          type: type,
          document: summary.latest[type],
          onTap: onOpen == null ? null : () => onOpen!(type),
        ),
      ],
    ],
  );
}

class const _DocumentRow({
  super.key,
  required this.type,
  required this.document,
  required this.onTap,
}) extends StatelessWidget {
  final DriverDocumentType type;
  final DriverDocument? document;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final semantic = context.semanticColors;
    final status = document?.status ?? DriverDocumentStatus.missing;
    final isExpired = document?.isExpired ?? false;
    final daysLeft = document?.daysUntilExpiry();
    final (icon, color, background, detail) = switch (status) {
      DriverDocumentStatus.missing => (
        AppIcons.circleEmpty,
        colors.onSurfaceVariant,
        colors.surfaceContainerHighest,
        status.label,
      ),
      DriverDocumentStatus.pending => (
        AppIcons.clock,
        semantic.info,
        semantic.infoContainer,
        status.label,
      ),
      DriverDocumentStatus.rejected => (
        AppIcons.alertCircle,
        colors.error,
        colors.errorContainer,
        status.label,
      ),
      DriverDocumentStatus.approved when isExpired => (
        AppIcons.alertCircle,
        colors.error,
        colors.errorContainer,
        'Expired ${document?.expiresOn}',
      ),
      DriverDocumentStatus.approved => (
        AppIcons.checkCircle,
        semantic.success,
        semantic.successContainer,
        daysLeft == null
            ? status.label
            : 'Approved until ${document?.expiresOn}',
      ),
    };
    final reason = status == DriverDocumentStatus.rejected
        ? document?.rejectionReason ?? ''
        : '';

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: [type.label, detail, if (reason.isNotEmpty) reason].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        overlayColor: AppQuietInteraction.focusOverlay(colors.primary),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              AppIconTile(icon, color: color, backgroundColor: background),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type.label,
                      style: context.textStyles.bodyLarge?.copyWith(
                        fontWeight: AppFontWeight.strong,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: context.textStyles.bodySmall?.copyWith(
                        color: color,
                      ),
                    ),
                    if (reason.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        reason,
                        style: context.textStyles.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppIcon(
                AppIcons.chevronRight,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
