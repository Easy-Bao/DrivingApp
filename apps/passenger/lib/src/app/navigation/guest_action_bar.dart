import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

class const GuestActionBar({
  super.key,
  required this.onSignUp,
  required this.onSignIn,
  required this.onHelp,
}) extends StatelessWidget {
  final VoidCallback onSignUp;
  final VoidCallback onSignIn;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final signUp = _authButton(context, 'Sign up', onSignUp, primary: false);
    final signIn = _authButton(context, 'Sign in', onSignIn, primary: true);
    final stackActions =
        MediaQuery.sizeOf(context).width < 300 ||
        MediaQuery.textScalerOf(context).scale(14) > 21;

    final colors = context.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.85)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppLayout.pagePadding,
            AppSpacing.md,
            AppLayout.pagePadding,
            AppSpacing.xs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stackActions)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    signUp,
                    const SizedBox(height: AppSpacing.md),
                    signIn,
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(child: signUp),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: signIn),
                  ],
                ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  key: const ValueKey<String>('guest-action-bar-help'),
                  onPressed: onHelp,
                  style:
                      AppQuietInteraction.textButtonStyle(
                        colors,
                        foregroundColor: colors.onSurfaceVariant,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                      ).copyWith(
                        minimumSize: const WidgetStatePropertyAll(
                          Size(
                            AppSize.minimumTouchTarget,
                            AppSize.minimumTouchTarget,
                          ),
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          LucideIcons.info,
                          size: 14,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          'Need help?',
                          textAlign: TextAlign.center,
                          style: context.textStyles.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _authButton(
    BuildContext context,
    String label,
    VoidCallback onPressed, {
    required bool primary,
  }) {
    final colors = context.colorScheme;
    final style = primary
        ? AppQuietInteraction.filledButtonStyle(context)
        : AppQuietInteraction.filledButtonStyle(context).copyWith(
            backgroundColor: WidgetStatePropertyAll(
              colors.surfaceContainerLowest,
            ),
            foregroundColor: WidgetStatePropertyAll(colors.onSurface),
            side: WidgetStatePropertyAll(
              BorderSide(color: colors.outlineVariant),
            ),
            overlayColor: AppQuietInteraction.focusOverlay(colors.primary),
          );
    return FilledButton(
      onPressed: onPressed,
      style: style.copyWith(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
        ),
      ),
      child: Text(label),
    );
  }
}
