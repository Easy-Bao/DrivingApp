import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/theme/typography.dart';
import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/layout.dart';
import 'package:design_system/src/tokens/motion.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/size.dart';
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

  static const _shortScreenHeight = 660.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final screenHeight =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewPaddingOf(context).vertical;
    final isShort = screenHeight < _shortScreenHeight;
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
                toolbarHeight: AppSize.minimumTouchTarget,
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
                      onBack == null
                          ? AppSpacing.xxl
                          : isShort
                          ? 0
                          : AppSpacing.sm,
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
                              screenHeight: screenHeight,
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
                          SizedBox(
                            height: isShort ? AppSpacing.md : AppSpacing.xl,
                          ),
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
                        footer == null ? 0 : AppSpacing.sm,
                        gutter,
                        AppSpacing.sm,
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

class const _AuthPicture({
  required this.isKeyboardOpen,
  required this.screenHeight,
  required this.child,
}) extends StatelessWidget {
  static const _shortestScreenWithPicture = 715.0;
  static const _shortestScreenWithFullPicture = 780.0;
  static const _smallHeight = 72.0;
  static const _fullHeight = AppSize.illustrationSize;

  final bool isKeyboardOpen;
  final double screenHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hasRoom =
        screenHeight >= _shortestScreenWithPicture &&
        !isKeyboardOpen &&
        MediaQuery.textScalerOf(context).scale(1) <= 1.4;
    return AnimatedSize(
      duration: AppMotion.resolveDuration(context, AppMotion.standard),
      curve: AppMotion.easeInOut,
      alignment: Alignment.topLeft,
      child: hasRoom
          ? Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: screenHeight >= _shortestScreenWithFullPicture
                        ? _fullHeight
                        : _smallHeight,
                  ),
                  child: FittedBox(fit: BoxFit.scaleDown, child: child),
                ),
              ),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
