import 'dart:developer' as developer;

import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/firebase_options.dart';
import 'package:passenger/src/app/app.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/navigation_observer.dart';
import 'package:passenger/src/app/router.dart';
import 'package:passenger/src/core/brand/brand_mark.dart';
import 'package:passenger/src/core/config/env_config.dart';
import 'package:passenger/src/core/telemetry/background_telemetry.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> bootstrapApp() async {
  final startupTask = developer.TimelineTask()..start('passenger.startup');
  final captureFirstFrameTiming = createFirstFrameTimingRecorder(
    'passenger.startup.first_frame',
  );
  var currentStage = 'initializing app';

  try {
    WidgetsFlutterBinding.ensureInitialized();
    configureClientErrorBoundary(appName: 'passenger-app');

    try {
      currentStage = 'stopping background telemetry';
      await traceTimelineStage(
        'passenger.startup.stop_background_service',
        BackgroundTelemetry.stopExistingServiceForStartup,
      );

      currentStage = 'loading local preferences';
      final preferences = await traceTimelineStage(
        'passenger.startup.load_preferences',
        SharedPreferences.getInstance,
      );

      currentStage = 'loading .env configuration';
      await traceTimelineStage(
        'passenger.startup.load_environment',
        () => dotenv.load(fileName: '.env', isOptional: true),
      );

      currentStage = 'connecting to Firebase';
      await traceTimelineStage(
        'passenger.startup.initialize_firebase',
        () => initializeFirebase(() => DefaultFirebaseOptions.currentPlatform),
      );

      currentStage = 'initializing crash reporting';
      await traceTimelineStage(
        'passenger.startup.sentry_and_app_runner',
        () => SentryFlutter.init(
          (options) {
            options.dsn = EnvConfig.sentryDsn;
            options.tracesSampleRate = 0.1;
            options.environment = EnvConfig.appEnvironment;
            hideRequestDetails(options);
          },
          appRunner: () async {
            currentStage = 'configuring dependencies and router';
            final dependencies = AppDependencies(preferences: preferences);
            final router = createAppRouter(
              initialLocation: HomeRoutes.fullHomePath,
              debugLogDiagnostics: kDebugMode,
              observers: [appNavigationObserver],
            );
            developer.Timeline.instantSync(
              'passenger.startup.initial_route_configured',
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
              'passenger.startup.initialize_map_provider',
              () => MapProvider.initialize(
                token: mapboxToken,
                nativeService: nativeService,
              ),
            );

            currentStage = 'loading launch animation';
            final launchMark = await traceTimelineStage(
              'passenger.startup.load_launch_animation',
              loadBrandMark,
            );

            captureFirstFrameTiming();
            runApp(
              App(
                dependencies: dependencies,
                router: router,
                launchMark: launchMark,
              ),
            );
          },
        ),
      );
    } catch (error, stackTrace) {
      captureFirstFrameTiming();
      showClientStartupFailure(
        appName: 'passenger-app',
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
