import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/layout.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:material_ui/material_ui.dart';

class AppAuthLayout extends StatelessWidget {
  const AppAuthLayout({
    super.key,
    required this.title,
    required this.description,
    required this.children,
    this.descriptionHighlight,
    this.onBack,
    this.footer,
    this.scrollController,
    this.progress,
  });

  final String title;
  final String description;
  final String? descriptionHighlight;
  final List<Widget> children;
  final VoidCallback? onBack;
  final Widget? footer;
  final ScrollController? scrollController;
  final Widget? progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    OutlineInputBorder border(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color, width: width),
        );

    final buttonShape = WidgetStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
    );

    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          border: border(context.colorScheme.outlineVariant),
          enabledBorder: border(context.colorScheme.outlineVariant),
          disabledBorder: border(context.colorScheme.outlineVariant),
          focusedBorder: border(context.colorScheme.primary, width: 1.5),
          errorBorder: border(context.colorScheme.error),
          focusedErrorBorder: border(context.colorScheme.error, width: 1.5),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: theme.filledButtonTheme.style?.copyWith(shape: buttonShape),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: theme.outlinedButtonTheme.style?.copyWith(shape: buttonShape),
        ),
      ),
      child: Scaffold(
        appBar: onBack == null
            ? null
            : AppBar(
                leading: IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: onBack,
                  icon: const AppIcon(AppIcons.arrowLeft),
                ),
              ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final gutter =
                  AppSpacing.xxl +
                  (constraints.maxWidth > AppLayout.authFormMaxWidth
                      ? (constraints.maxWidth - AppLayout.authFormMaxWidth) / 2
                      : 0);
              return CustomScrollView(
                controller: scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      gutter,
                      AppSpacing.xxl,
                      gutter,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (progress case final progress?) ...[
                            progress,
                            const SizedBox(height: AppSpacing.xxl),
                          ],
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: context.textStyles.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _buildDescription(context),
                          const SizedBox(height: AppSpacing.xxxl),
                          ...children,
                        ],
                      ),
                    ),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        gutter,
                        footer == null ? 0 : AppSpacing.xxl,
                        gutter,
                        AppSpacing.lg,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [?footer],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDescription(BuildContext context) {
    final baseStyle = context.textStyles.bodyMedium?.copyWith(
      color: context.colorScheme.onSurfaceVariant,
      height: 1.45,
    );
    final highlight = descriptionHighlight?.trim() ?? '';
    final start = highlight.isEmpty ? -1 : description.indexOf(highlight);
    if (start < 0) {
      return Text(description, style: baseStyle);
    }
    final end = start + highlight.length;
    return Text.rich(
      TextSpan(
        children: [
          if (start > 0) TextSpan(text: description.substring(0, start)),
          TextSpan(
            text: description.substring(start, end),
            style: baseStyle?.copyWith(
              color: context.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (end < description.length)
            TextSpan(text: description.substring(end)),
        ],
      ),
      style: baseStyle,
    );
  }
}
