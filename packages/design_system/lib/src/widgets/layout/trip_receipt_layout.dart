import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/layout.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:material_ui/material_ui.dart';

class TripReceiptLayout extends StatelessWidget {
  const TripReceiptLayout({
    super.key,
    required this.onBack,
    required this.child,
    this.dateLabel,
  });

  static const _maximumToolbarHeight = 72.0;

  final VoidCallback onBack;
  final String? dateLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final neutralColors = colors.brightness == Brightness.light
        ? colors.copyWith(
            surface: colors.surfaceContainerLowest,
            surfaceContainerHighest: colors.onSurface.withValues(alpha: 0.05),
            onSurfaceVariant: colors.onSurfaceVariant,
            outlineVariant: colors.onSurface.withValues(alpha: 0.09),
          )
        : colors;
    return Theme(
      data: theme.copyWith(colorScheme: neutralColors),
      child: Scaffold(
        backgroundColor: colors.surface,
        appBar: AppBar(
          toolbarHeight: MediaQuery.textScalerOf(context)
              .scale(kToolbarHeight)
              .clamp(kToolbarHeight, _maximumToolbarHeight),
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: onBack,
            icon: const AppIcon(AppIcons.arrowLeft, size: 20),
          ),
          title: Text(dateLabel ?? 'Ride details', maxLines: 2),
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.contentMaxWidth,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxl,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                  AppSpacing.xxl,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
