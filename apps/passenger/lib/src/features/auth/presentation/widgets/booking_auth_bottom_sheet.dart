import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

enum BookingAuthAction() {
  signIn,
  signUp,
}

Future<BookingAuthAction?> showBookingAuthBottomSheet(
  BuildContext context, {
  String title = 'Sign in to book a ride',
  String message = 'Sign in or create an account to see your route and fare. Your trip details are saved and ready once you sign in.',
}) {
  return showModalBottomSheet<BookingAuthAction>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    showDragHandle: false,
    barrierColor: context.colorScheme.onSurface.withValues(alpha: 0.54),
    useSafeArea: true,
    sheetAnimationStyle: AnimationStyle(
      duration: AppMotion.resolveDuration(context, AppMotion.sheet),
      reverseDuration: AppMotion.resolveDuration(
        context,
        AppMotion.routeReverse,
      ),
      curve: AppMotion.drawer,
      reverseCurve: AppMotion.drawerReverse,
    ),
    builder: (_) => BookingAuthBottomSheet(title: title, message: message),
  );
}

class const BookingAuthBottomSheet({
  super.key,
  this.title = 'Sign in to book a ride',
  this.message = 'Sign in or create an account to see your route and fare. Your trip details are saved and ready once you sign in.',
}) extends StatelessWidget {
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return AppBottomSheetContainer(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.md,
        AppSpacing.xxl,
        AppSpacing.xxl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.md),
            ExcludeSemantics(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.outlineVariant),
                ),
                alignment: Alignment.center,
                child: Icon(
                  LucideIcons.lock,
                  size: 22,
                  color: colors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Semantics(
              header: true,
              child: Text(
                title,
                style: context.textStyles.titleLarge?.copyWith(
                  fontSize: 18,
                  color: colors.onSurface,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                message,
                style: context.textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () =>
                    Navigator.of(context).pop(BookingAuthAction.signIn),
                style: AppQuietInteraction.filledButtonStyle(context),
                child: const Text('Sign in'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).pop(BookingAuthAction.signUp),
                style: AppQuietInteraction.outlinedButtonStyle(context),
                child: const Text('Create account'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
