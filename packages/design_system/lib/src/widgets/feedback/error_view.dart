import 'dart:developer' as developer;
import 'dart:ui';

import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:design_system/src/widgets/iconography/illustration.dart';
import 'package:flutter/foundation.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';

VoidCallback createFirstFrameTimingRecorder(String timelineEventName) {
  var registered = false;
  return () {
    if (registered) return;
    registered = true;

    late final TimingsCallback callback;
    callback = (timings) {
      if (timings.isEmpty) return;
      WidgetsBinding.instance.removeTimingsCallback(callback);
      final timing = timings.first;
      developer.Timeline.instantSync(
        timelineEventName,
        arguments: {
          'build_duration_us': timing.buildDuration.inMicroseconds,
          'raster_duration_us': timing.rasterDuration.inMicroseconds,
        },
      );
    };
    WidgetsBinding.instance.addTimingsCallback(callback);
  };
}

void configureClientErrorBoundary({required String appName}) {
  FlutterError.onError = (details) {
    if (kDebugMode) FlutterError.presentError(details);
    developer.log(
      'Unhandled framework error.',
      name: appName,
      error: details.exception,
      stackTrace: details.stack ?? StackTrace.empty,
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    if (kDebugMode) {
      debugPrint('[$appName] Unhandled asynchronous error: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    developer.log(
      'Unhandled asynchronous error.',
      name: appName,
      error: error,
      stackTrace: stackTrace,
    );
    return true;
  };
  ErrorWidget.builder = (details) {
    if (kDebugMode) {
      return SafeClientErrorView(
        title: 'Widget build error',
        message: details.exceptionAsString(),
      );
    }
    return const SafeClientErrorView();
  };
}

({String title, String message}) resolveStartupErrorPresentation({
  required Object error,
  required StackTrace stackTrace,
  String? stage,
  bool includeDebugDetails = kDebugMode,
}) {
  final failure = ErrorHandler.getAppFailure(error, stackTrace);
  final isTechnical =
      failure.type == ErrorType.unknown ||
      failure.type == ErrorType.configuration;
  if (includeDebugDetails && isTechnical) {
    final step = stage == null ? 'during startup' : 'while $stage';
    return (
      title: stage == null ? 'Startup failed' : 'Startup failed ($stage)',
      message: 'Failed $step: $error',
    );
  }
  if (failure.type == ErrorType.unknown) {
    return (
      title: 'Unable to open the app',
      message: 'Close the app and open it again.',
    );
  }
  return (
    title: failure.title ?? 'Unable to open the app',
    message: failure.userMessage,
  );
}

void showClientStartupFailure({
  required String appName,
  required ThemeData theme,
  required Object error,
  required StackTrace stackTrace,
  String? stage,
}) {
  final stageLabel = stage == null ? '' : ' during $stage';
  developer.log(
    '$appName startup failed$stageLabel.',
    name: appName,
    error: error,
    stackTrace: stackTrace,
    level: 1000,
  );
  if (kDebugMode) {
    debugPrint('[$appName] Startup failed$stageLabel: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  final presentation = resolveStartupErrorPresentation(
    error: error,
    stackTrace: stackTrace,
    stage: stage,
  );
  runApp(
    SafeClientErrorApp(
      theme: theme,
      title: presentation.title,
      message: presentation.message,
    ),
  );
}

class const SafeClientErrorApp({
  required this.message,
  required this.theme,
  this.title,
  super.key,
}) extends StatelessWidget {
  final String? title;
  final String message;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: Scaffold(
        body: SafeClientErrorView(title: title, message: message),
      ),
    );
  }
}

class const SafeClientErrorView({
  this.title,
  this.message = 'This section could not be displayed. Try again.',
  super.key,
}) extends StatelessWidget {
  final String? title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasTitle = title != null && title!.trim().isNotEmpty;
    final content = Material(
      color: colorScheme.surface,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasTitle) ...[
                  Semantics(
                    header: true,
                    child: Text(
                      title!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (Directionality.maybeOf(context) != null) return content;
    return Directionality(textDirection: TextDirection.ltr, child: content);
  }
}

class AppRetryErrorView extends StatelessWidget {
  const AppRetryErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.title,
    this.actionLabel = 'Retry',
    this.icon,
    this.illustration,
    this.secondaryAction,
    this.alignment = Alignment.center,
    this.padding,
  });

  final String? title;
  final String message;
  final VoidCallback onRetry;
  final String actionLabel;
  final IconData? icon;
  final AppIllustration? illustration;
  final Widget? secondaryAction;
  final AlignmentGeometry alignment;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasTitle = title != null && title!.trim().isNotEmpty;
    final illustration = this.illustration;
    final isIllustrated = illustration != null;
    final resolvedPadding =
        padding ??
        (isIllustrated
            ? const EdgeInsets.all(AppSpacing.xxl)
            : const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.lg,
              ));

    return Align(
      alignment: alignment,
      heightFactor: alignment == Alignment.center ? null : 1.0,
      child: SingleChildScrollView(
        primary: false,
        padding: resolvedPadding,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isIllustrated ? 300.0 : 340.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (illustration != null) ...[
                AppIllustrationPicture(illustration),
                const SizedBox(height: AppSpacing.xl),
              ] else if (icon != null) ...[
                ExcludeSemantics(
                  child: AppIcon(
                    icon!,
                    size: 22,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (hasTitle) ...[
                Semantics(
                  header: true,
                  child: Text(
                    title!,
                    textAlign: TextAlign.center,
                    style:
                        (isIllustrated
                                ? theme.textTheme.titleLarge
                                : theme.textTheme.titleSmall)
                            ?.copyWith(color: colorScheme.onSurface),
                  ),
                ),
                SizedBox(height: isIllustrated ? AppSpacing.sm : AppSpacing.xs),
              ],
              Text(
                message,
                textAlign: TextAlign.center,
                style:
                    (isIllustrated
                            ? theme.textTheme.bodyMedium
                            : theme.textTheme.bodySmall)
                        ?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: isIllustrated ? null : 1.35,
                        ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  TextButton(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: colorScheme.onSurface,
                      enableFeedback: false,
                      splashFactory: NoSplash.splashFactory,
                    ),
                    child: Text(actionLabel, textAlign: TextAlign.center),
                  ),
                  ?secondaryAction,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
