import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/theme/typography.dart';
import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/layout.dart';
import 'package:design_system/src/tokens/motion.dart';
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
    this.picture,
  });

  final String title;
  final String description;
  final String? descriptionHighlight;
  final List<Widget> children;
  final VoidCallback? onBack;
  final Widget? footer;
  final ScrollController? scrollController;
  final Widget? progress;
  final Widget? picture;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    OutlineInputBorder border(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color, width: width),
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
                          if (picture case final picture?)
                            _AuthPicture(
                              isKeyboardOpen: isKeyboardOpen,
                              child: picture,
                            ),
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: context.textStyles.displaySmall,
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
              fontWeight: AppFontWeight.strong,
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

class const _AuthPicture({required this.isKeyboardOpen, required this.child})
    extends StatelessWidget {
  static const _shortestScreenWithPicture = 700.0;

  final bool isKeyboardOpen;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hasRoom =
        MediaQuery.sizeOf(context).height >= _shortestScreenWithPicture &&
        !isKeyboardOpen &&
        MediaQuery.textScalerOf(context).scale(1) <= 1.4;
    return AnimatedSize(
      duration: AppMotion.resolveDuration(context, AppMotion.standard),
      curve: AppMotion.easeInOut,
      alignment: Alignment.topLeft,
      child: hasRoom
          ? Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              child: Align(alignment: Alignment.centerLeft, child: child),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
