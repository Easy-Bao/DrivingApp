import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

typedef AppHelpTopic = ({String question, String answer});

class const AppHelpSupportPage({
  super.key,
  required this.onBack,
  required this.topics,
  this.supportEmail,
  this.onEmailSupport,
}) extends StatelessWidget {
  final VoidCallback onBack;
  final List<AppHelpTopic> topics;
  final String? supportEmail;
  final Future<void> Function(String email)? onEmailSupport;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textStyles;
    final email = supportEmail?.trim() ?? '';
    final onEmailSupport = this.onEmailSupport;
    final expansionStyle = AppMotion.reduceMotion(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: AppMotion.medium,
            reverseDuration: AppMotion.fast,
            curve: AppMotion.easeOut,
            reverseCurve: AppMotion.easeOutReverse,
          );

    return AppSecondaryPage(
      title: 'Help and support',
      onBack: onBack,
      maxWidth: AppLayout.pageMaxWidth,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth < 360
              ? AppLayout.pagePadding
              : AppLayout.pagePaddingWide;
          return ListView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              AppSpacing.md,
              horizontalPadding,
              AppSpacing.xxxl,
            ),
            children: [
              Text(
                'In an emergency, call your local emergency number first.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              for (final topic in topics)
                ExpansionTile(
                  shape: const Border(),
                  collapsedShape: const Border(),
                  expansionAnimationStyle: expansionStyle,
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: AppSpacing.md),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  title: Text(
                    topic.question,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  children: [
                    Text(
                      topic.answer,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.xxl),
              Semantics(
                header: true,
                child: Text(
                  'Contact support',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (email.isEmpty)
                Text(
                  'Support contact is not available in this version.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                )
              else ...[
                SelectableText(
                  email,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (onEmailSupport != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    key: const ValueKey<String>('help-email-support'),
                    onPressed: () => unawaited(onEmailSupport(email)),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppSize.controlHeight),
                    ),
                    child: const Text('Email support'),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}
