import 'dart:developer' as developer;

import 'package:design_system/design_system.dart';
import 'package:driver/firebase_options.dart';
import 'package:driver/src/app/app.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/router.dart';
import 'package:driver/src/core/brand/brand_mark.dart';
import 'package:driver/src/core/config/env_config.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/telemetry/background_telemetry.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> bootstrapApp() async {
  final startupTask = developer.TimelineTask()..start('driver.startup');
  final captureFirstFrameTiming = createFirstFrameTimingRecorder(
    'driver.startup.first_frame',
  );
  var currentStage = 'initializing app';

  try {
    WidgetsFlutterBinding.ensureInitialized();
    configureClientErrorBoundary(appName: 'driver-app');

    try {
      currentStage = 'loading startup configuration';
      final startupSessionCheck = SessionStore();
      final stopServiceTask = traceTimelineStage<void>(
        'driver.startup.stop_background_service',
        () =>
            BackgroundTelemetry.stopIdleServiceForStartup(startupSessionCheck),
      );
      final preferencesTask = traceTimelineStage(
        'driver.startup.load_preferences',
        SharedPreferences.getInstance,
      );
      final sessionTask = traceTimelineStage(
        'driver.startup.restore_session',
        () => _hasSession(startupSessionCheck),
      );
      final environmentTask = traceTimelineStage<void>(
        'driver.startup.load_environment',
        () => dotenv.load(fileName: '.env', isOptional: true),
      );
      final firebaseTask = traceTimelineStage(
        'driver.startup.initialize_firebase',
        () => initializeFirebase(() => DefaultFirebaseOptions.currentPlatform),
      );

      await Future.wait<void>([
        stopServiceTask,
        preferencesTask.then<void>((_) {}),
        sessionTask.then<void>((_) {}),
        environmentTask,
        firebaseTask.then<void>((_) {}),
      ]);
      final preferences = await preferencesTask;
      final hasSession = await sessionTask;
      final sessionService = SessionStore(preferences: preferences);

      currentStage = 'initializing crash reporting';
      await traceTimelineStage(
        'driver.startup.sentry_and_app_runner',
        () => SentryFlutter.init(
          (options) {
            options.dsn = EnvConfig.sentryDsn;
            options.tracesSampleRate = 0.1;
            options.environment = EnvConfig.appEnvironment;
            hideRequestDetails(options);
          },
          appRunner: () async {
            currentStage = 'configuring dependencies and router';
            final router = createAppRouter(
              initialLocation: hasSession
                  ? DashboardRoutes.fullDashboardPath
                  : AuthRoutes.signinPath,
              debugLogDiagnostics: kDebugMode,
            );
            final dependencies = AppDependencies(
              preferences: preferences,
              sessionStore: sessionService,
              onSessionExpiredRedirect: () {
                if (router.routerDelegate.currentConfiguration.uri.path ==
                    AuthRoutes.signinPath) {
                  return;
                }
                router.go(const SignInRoute(sessionExpired: true).location);
              },
            );
            developer.Timeline.instantSync(
              'driver.startup.initial_route_configured',
            );

            currentStage = 'reading API configuration';
            final apiBaseUri = EnvConfig.apiBaseUri;
            final nativeService = MapNativeService(
              placeServiceBaseUri: apiBaseUri,
              dio: dependencies.dio,
            );
            final mapboxToken = EnvConfig.mapboxPublicToken;
            if (mapboxToken == null) {
              debugPrint(
                'Mapbox is disabled because MAPBOX_PUBLIC_TOKEN is missing.',
              );
            }

            currentStage = 'initializing map services';
            await traceTimelineStage(
              'driver.startup.initialize_map_provider',
              () => MapProvider.initialize(
                token: mapboxToken,
                nativeService: nativeService,
              ),
            );

            currentStage = 'loading launch animation';
            final launchMark = await traceTimelineStage(
              'driver.startup.load_launch_animation',
              loadBrandMark,
            );

            captureFirstFrameTiming();
            runApp(
              App(
                dependencies: dependencies,
                router: router,
                launchMark: launchMark,
                signedIn: hasSession,
              ),
            );
          },
        ),
      );
    } catch (error, stackTrace) {
      captureFirstFrameTiming();
      showClientStartupFailure(
        appName: 'driver-app',
        theme: AppTheme.main,
        error: error,
        stackTrace: stackTrace,
        stage: currentStage,
      );
    }
  } finally {
    startupTask.finish();
  }
}

Future<bool> _hasSession(SessionStore sessionService) async {
  try {
    return await sessionService.restoreSessionOnLaunch();
  } catch (_) {
    return false;
  }
}
