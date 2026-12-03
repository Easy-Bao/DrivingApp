import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// The date the current Terms of Service and Privacy Policy took effect.
/// Change it whenever either document changes in substance.
const legalDocumentsEffectiveDate = 'December 3, 2026';

typedef LegalSection = ({String title, String body});

/// A titled, numbered legal document shown as a secondary page.
class const LegalDocumentPage({
  super.key,
  required this.pageTitle,
  required this.heading,
  required this.sections,
  required this.onBack,
  this.supportEmail,
}) extends StatelessWidget {
  final String pageTitle;
  final String heading;
  final List<LegalSection> sections;
  final VoidCallback onBack;

  /// Shown at the end so readers know where to send questions.
  final String? supportEmail;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final contact = supportEmail?.trim();

    return AppSecondaryPage(
      title: pageTitle,
      onBack: onBack,
      maxWidth: 600,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth < 360
              ? AppLayout.pagePadding
              : AppLayout.pagePaddingWide;
          return SelectionArea(
            child: ListView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                AppSpacing.md,
                horizontalPadding,
                48,
              ),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    heading,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                Text(
                  'Effective $legalDocumentsEffectiveDate',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                ),
                for (var index = 0; index < sections.length; index++) ...[
                  _LegalSectionView(
                    number: (index + 1).toString().padLeft(2, '0'),
                    title: sections[index].title,
                    body: sections[index].body,
                  ),
                  if (index != sections.length - 1)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: colorScheme.outlineVariant.withValues(alpha: 0.65),
                    ),
                ],
                if (contact != null && contact.isNotEmpty) ...[
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.65),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Questions: $contact',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class const _LegalSectionView({
  required this.number,
  required this.title,
  required this.body,
}) extends StatelessWidget {
  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: ExcludeSemantics(
              child: Text(
                number,
                style: textTheme.labelSmall?.tabular.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  label: '$number. $title',
                  child: ExcludeSemantics(
                    child: Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  body,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.55,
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
