import 'package:design_system/src/theme/semantic_colors.dart';
import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/motion.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/size.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:material_ui/material_ui.dart';

enum LocationAccessOverlayState {
  checking,
  permissionDenied,
  serviceDisabled,
  permissionDeniedForever,
}

class const LocationAccessOverlay({
  super.key,
  required this.state,
  required this.appName,
  this.message,
  this.onTurnOnLocation,
  this.onOpenAppSettings,
  this.onTryAgain,
}) extends StatelessWidget {
  final LocationAccessOverlayState state;
  final String appName;
  final String? message;
  final VoidCallback? onTurnOnLocation;
  final VoidCallback? onOpenAppSettings;
  final VoidCallback? onTryAgain;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final sheetDuration = AppMotion.resolveDuration(context, AppMotion.sheet);
    final barrierDuration = AppMotion.resolveDuration(
      context,
      AppMotion.medium,
    );
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: '$appName location access',
      child: Stack(
        fit: StackFit.expand,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: barrierDuration,
            curve: AppMotion.easeOut,
            builder: (context, opacity, _) => ModalBarrier(
              dismissible: false,
              color: colorScheme.scrim.withValues(alpha: 0.4 * opacity),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: double.infinity,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 1, end: 0),
                duration: sheetDuration,
                curve: AppMotion.drawer,
                builder: (context, slideProgress, child) =>
                    FractionalTranslation(
                      translation: Offset(0, slideProgress),
                      child: child,
                    ),
                child: AnimatedSize(
                  duration: AppMotion.resolveDuration(
                    context,
                    AppMotion.medium,
                  ),
                  curve: AppMotion.easeOut,
                  alignment: Alignment.bottomCenter,
                  child: _LocationAccessSheet(
                    state: state,
                    appName: appName,
                    message: message,
                    onTurnOnLocation: onTurnOnLocation,
                    onOpenAppSettings: onOpenAppSettings,
                    onTryAgain: onTryAgain,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _LocationAccessSheet({
  required this.state,
  required this.appName,
  this.message,
  this.onTurnOnLocation,
  this.onOpenAppSettings,
  this.onTryAgain,
}) extends StatelessWidget {
  final LocationAccessOverlayState state;
  final String appName;
  final String? message;
  final VoidCallback? onTurnOnLocation;
  final VoidCallback? onOpenAppSettings;
  final VoidCallback? onTryAgain;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semanticColors = context.semanticColors;
    final presentation = _presentation;
    final primaryAction = _primaryAction;
    final (badgeBg, badgeFg) = presentation.colors(colorScheme, semanticColors);
    return Material(
      key: const ValueKey<String>('location-access-overlay-sheet'),
      color: colorScheme.surfaceContainerLowest,
      elevation: 0,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          width: AppSize.controlHeight,
                          height: AppSize.controlHeight,
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                          alignment: Alignment.center,
                          child: state == LocationAccessOverlayState.checking
                              ? SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: badgeFg,
                                  ),
                                )
                              : AppIcon(
                                  presentation.icon,
                                  size: 24,
                                  color: badgeFg,
                                ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Semantics(
                          container: true,
                          liveRegion: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  presentation.title,
                                  style: context.textStyles.titleLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.3,
                                      ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                message ?? presentation.message,
                                style: context.textStyles.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (primaryAction != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                      onPressed: primaryAction.callback,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppSize.controlHeight,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        enableFeedback: false,
                        splashFactory: NoSplash.splashFactory,
                      ),
                      child: Text(
                        primaryAction.label,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  if (onTryAgain != null &&
                      state != LocationAccessOverlayState.permissionDenied &&
                      state != LocationAccessOverlayState.checking) ...[
                    const SizedBox(height: AppSpacing.xs),
                    TextButton(
                      onPressed: onTryAgain,
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppSize.minimumTouchTarget,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        enableFeedback: false,
                        splashFactory: NoSplash.splashFactory,
                      ),
                      child: const Text(
                        'Try again',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  if (state == LocationAccessOverlayState.checking)
                    const Padding(
                      padding: EdgeInsets.only(top: AppSpacing.lg),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  _LocationAccessPresentation get _presentation {
    return switch (state) {
      LocationAccessOverlayState.checking => const _LocationAccessPresentation(
        icon: AppIcons.loader,
        title: 'Checking location',
        message: 'This takes a moment.',
        tone: _LocationAccessTone.neutral,
      ),
      LocationAccessOverlayState.permissionDenied =>
        _LocationAccessPresentation(
          icon: AppIcons.pin,
          title: 'Location access needed',
          message: 'Allow location so $appName can keep pickups accurate.',
          tone: _LocationAccessTone.primary,
        ),
      LocationAccessOverlayState.serviceDisabled => _LocationAccessPresentation(
        icon: AppIcons.pinOff,
        title: 'Location services are off',
        message: 'Turn on location so $appName can keep pickups accurate.',
        tone: _LocationAccessTone.warning,
      ),
      LocationAccessOverlayState.permissionDeniedForever =>
        _LocationAccessPresentation(
          icon: AppIcons.settings,
          title: 'Location is blocked',
          message: 'Allow location in Settings, then return to $appName.',
          tone: _LocationAccessTone.error,
        ),
    };
  }

  _LocationAccessAction? get _primaryAction {
    return switch (state) {
      LocationAccessOverlayState.checking => null,
      LocationAccessOverlayState.permissionDenied =>
        onTryAgain == null
            ? null
            : _LocationAccessAction(label: 'Try again', callback: onTryAgain!),
      LocationAccessOverlayState.serviceDisabled =>
        onTurnOnLocation == null
            ? null
            : _LocationAccessAction(
                label: 'Turn on location',
                callback: onTurnOnLocation!,
              ),
      LocationAccessOverlayState.permissionDeniedForever =>
        onOpenAppSettings == null
            ? null
            : _LocationAccessAction(
                label: 'Open settings',
                callback: onOpenAppSettings!,
              ),
    };
  }
}

enum _LocationAccessTone { neutral, primary, warning, error }

class const _LocationAccessPresentation({
  required this.icon,
  required this.title,
  required this.message,
  required this.tone,
}) {
  final IconData icon;
  final String title;
  final String message;
  final _LocationAccessTone tone;

  (Color, Color) colors(
    ColorScheme colorScheme,
    AppSemanticColors semanticColors,
  ) {
    return switch (tone) {
      _LocationAccessTone.neutral => (
        colorScheme.surfaceContainerHighest,
        colorScheme.onSurfaceVariant,
      ),
      _LocationAccessTone.primary => (
        colorScheme.primaryContainer,
        colorScheme.onPrimaryContainer,
      ),
      _LocationAccessTone.warning => (
        semanticColors.warningContainer,
        semanticColors.onWarningContainer,
      ),
      _LocationAccessTone.error => (
        colorScheme.errorContainer,
        colorScheme.onErrorContainer,
      ),
    };
  }
}

class const _LocationAccessAction({
  required this.label,
  required this.callback,
}) {
  final String label;
  final VoidCallback callback;
}
