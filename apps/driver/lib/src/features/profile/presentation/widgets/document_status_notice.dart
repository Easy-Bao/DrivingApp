import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:material_ui/material_ui.dart';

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
