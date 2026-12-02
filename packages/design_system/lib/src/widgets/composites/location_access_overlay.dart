import 'package:design_system/src/theme/semantic_colors.dart';
import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/radius.dart';
import 'package:design_system/src/tokens/size.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

enum LocationAccessOverlayState {
  checking,
  permissionDenied,
  serviceDisabled,
  permissionDeniedForever,
}

/// Keeps location recovery visible without replacing the route underneath it.
class const LocationAccessOverlay({
  super.key,
  required this.state,
  required this.appName,
  this.message,
  this.onOpenLocationSettings,
  this.onOpenAppSettings,
  this.onTryAgain,
}) extends StatelessWidget {
  final LocationAccessOverlayState state;
  final String appName;
  final String? message;
  final VoidCallback? onOpenLocationSettings;
  final VoidCallback? onOpenAppSettings;
  final VoidCallback? onTryAgain;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: '$appName location access',
      child: Stack(
        fit: StackFit.expand,
        children: [
          ModalBarrier(
            dismissible: false,
            color: colorScheme.scrim.withValues(alpha: 0.36),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: double.infinity,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 1, end: 0),
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                builder: (context, slideProgress, child) => LayoutBuilder(
                  builder: (context, constraints) => Transform.translate(
                    offset: Offset(0, constraints.maxHeight * slideProgress),
                    child: child,
                  ),
                ),
                child: _LocationAccessSheet(
                  state: state,
                  appName: appName,
                  message: message,
                  onOpenLocationSettings: onOpenLocationSettings,
                  onOpenAppSettings: onOpenAppSettings,
                  onTryAgain: onTryAgain,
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
  this.onOpenLocationSettings,
  this.onOpenAppSettings,
  this.onTryAgain,
}) extends StatelessWidget {
  final LocationAccessOverlayState state;
  final String appName;
  final String? message;
  final VoidCallback? onOpenLocationSettings;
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
                            borderRadius: BorderRadius.circular(17),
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
                              : Icon(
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
                              Text(
                                presentation.title,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                message ?? presentation.message,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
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
                      padding: EdgeInsets.only(top: 16),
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
      LocationAccessOverlayState.checking => _LocationAccessPresentation(
        icon: LucideIcons.loader_circle,
        title: 'Checking location access',
        message: '$appName is checking your phone settings and permission.',
        tone: _LocationAccessTone.neutral,
      ),
      LocationAccessOverlayState.permissionDenied =>
        _LocationAccessPresentation(
          icon: LucideIcons.map_pin,
          title: 'Location access needed',
          message: 'Allow location so $appName can keep pickups accurate.',
          tone: _LocationAccessTone.primary,
        ),
      LocationAccessOverlayState.serviceDisabled => _LocationAccessPresentation(
        icon: LucideIcons.map_pin_off,
        title: 'Location services are off',
        message:
            'Turn on your phone location service, then return to $appName.',
        tone: _LocationAccessTone.warning,
      ),
      LocationAccessOverlayState.permissionDeniedForever =>
        _LocationAccessPresentation(
          icon: LucideIcons.settings,
          title: 'Location permission is blocked',
          message: 'Allow location in app settings, then return to $appName.',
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
        onOpenLocationSettings == null
            ? null
            : _LocationAccessAction(
                label: 'Open Location Settings',
                callback: onOpenLocationSettings!,
              ),
      LocationAccessOverlayState.permissionDeniedForever =>
        onOpenAppSettings == null
            ? null
            : _LocationAccessAction(
                label: 'Open App Settings',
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
