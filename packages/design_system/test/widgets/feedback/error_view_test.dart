import 'dart:ui';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('SafeClientErrorView renders title and specific message', (
    tester,
  ) async {
    await tester.pumpWidget(
      SafeClientErrorApp(
        theme: ThemeData(),
        title: 'Unable to open the app',
        message: 'Close the app and open it again.',
      ),
    );

    expect(find.text('Unable to open the app'), findsOneWidget);
    expect(find.text('Close the app and open it again.'), findsOneWidget);
  });

  testWidgets('SafeClientErrorView renders safely without Directionality', (
    tester,
  ) async {
    await tester.pumpWidget(
      const SafeClientErrorView(
        title: 'Widget build error',
        message: 'Missing provider',
      ),
    );

    expect(find.text('Widget build error'), findsOneWidget);
    expect(find.text('Missing provider'), findsOneWidget);
  });

  test('startup errors stay plain outside debug builds', () {
    final configError = resolveStartupErrorPresentation(
      error: const ConfigurationException('API_BASE_URL is required.'),
      stackTrace: StackTrace.empty,
      stage: 'reading API configuration',
      includeDebugDetails: false,
    );
    expect(configError.title, 'Unable to open the app');
    expect(configError.message, 'Update the app or try again later.');

    final stageError = resolveStartupErrorPresentation(
      error: StateError('secret internal path'),
      stackTrace: StackTrace.empty,
      stage: 'initializing map services',
      includeDebugDetails: false,
    );
    expect(stageError.title, 'Unable to open the app');
    expect(stageError.message, 'Close the app and open it again.');
  });

  test('startup errors keep the details in debug builds', () {
    final configError = resolveStartupErrorPresentation(
      error: const ConfigurationException('API_BASE_URL is required.'),
      stackTrace: StackTrace.empty,
      stage: 'reading API configuration',
      includeDebugDetails: true,
    );
    expect(configError.message, contains('API_BASE_URL is required.'));

    final stageError = resolveStartupErrorPresentation(
      error: StateError('missing mapbox plugin'),
      stackTrace: StackTrace.empty,
      stage: 'initializing map services',
      includeDebugDetails: true,
    );
    expect(stageError.title, 'Startup failed (initializing map services)');
    expect(stageError.message, contains('missing mapbox plugin'));
  });

  testWidgets('configureClientErrorBoundary surfaces widget error context', (
    tester,
  ) async {
    final previousOnError = FlutterError.onError;
    final previousPlatformOnError = PlatformDispatcher.instance.onError;
    final previousErrorWidgetBuilder = ErrorWidget.builder;
    addTearDown(() {
      FlutterError.onError = previousOnError;
      PlatformDispatcher.instance.onError = previousPlatformOnError;
      ErrorWidget.builder = previousErrorWidgetBuilder;
    });

    configureClientErrorBoundary(appName: 'test-app');
    final built = ErrorWidget.builder(
      FlutterErrorDetails(exception: StateError('bad layout state')),
    );

    await tester.pumpWidget(built);

    expect(find.byType(SafeClientErrorView), findsOneWidget);
    expect(find.textContaining('Something went wrong'), findsNothing);
    expect(find.textContaining('bad layout state'), findsOneWidget);
  });

  testWidgets('AppRetryErrorView surfaces title, message, and retry callback', (
    tester,
  ) async {
    var retried = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppRetryErrorView(
            title: 'Connection error',
            message: 'Unable to connect. Try again.',
            actionLabel: 'Retry activity',
            onRetry: () => retried++,
          ),
        ),
      ),
    );

    expect(find.text('Connection error'), findsOneWidget);
    expect(find.text('Unable to connect. Try again.'), findsOneWidget);
    await tester.tap(find.text('Retry activity'));
    expect(retried, 1);
  });

  testWidgets('AppRetryErrorView matches illustrated empty view hierarchy', (
    tester,
  ) async {
    final theme = AppTheme.main;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: AppRetryErrorView(
            illustration: AppIllustration.offline,
            title: 'Unable to load trips',
            message: 'Check your internet connection.',
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(
              top: AppSize.emptyStateKeyboardTopPadding,
              left: AppSpacing.xxl,
              right: AppSpacing.xxl,
              bottom: AppSpacing.xxl,
            ),
            onRetry: () {},
          ),
        ),
      ),
    );

    final title = tester.widget<Text>(find.text('Unable to load trips'));
    final message = tester.widget<Text>(
      find.text('Check your internet connection.'),
    );
    expect(title.style?.fontSize, theme.textTheme.titleLarge?.fontSize);
    expect(message.style?.fontSize, theme.textTheme.bodyMedium?.fontSize);
    final align = tester.widget<Align>(
      find
          .descendant(
            of: find.byType(AppRetryErrorView),
            matching: find.byType(Align),
          )
          .first,
    );
    expect(align.alignment, Alignment.topCenter);
    expect(align.heightFactor, 1.0);
  });
}
