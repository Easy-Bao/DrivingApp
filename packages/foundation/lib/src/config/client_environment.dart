import 'package:foundation/src/errors/exceptions.dart';
import 'package:foundation/src/network/api_base_uri.dart';

class ClientEnvironment {
  ClientEnvironment({
    required this.environment,
    required this.buildValues,
    required this.allowInsecureHttp,
    required this.isAndroid,
  });

  final Map<String, String> environment;
  final Map<String, String> buildValues;
  final bool allowInsecureHttp;
  final bool isAndroid;

  String? get mapboxPublicToken {
    final token = value('MAPBOX_PUBLIC_TOKEN')?.trim();
    return token == null || token.isEmpty ? null : token;
  }

  String get appEnvironment {
    final configured = value('APP_ENV')?.trim();
    return configured == null || configured.isEmpty
        ? 'development'
        : configured;
  }

  String get sentryDsn => value('SENTRY_DSN') ?? '';

  Uri? get websiteUri {
    final rawUrl = value('WEBSITE_URL')?.trim() ?? '';
    if (rawUrl.isEmpty) return null;
    try {
      return _resolveOrigin(rawUrl);
    } on FormatException {
      return null;
    }
  }

  bool get isPhysicalDevice => flag('PHYSICAL_DEVICE');

  bool get usesAdbReverse => flag('ANDROID_USE_ADB_REVERSE');

  Uri get apiBaseUri {
    final rawUrl = value('API_BASE_URL');
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      throw ConfigurationException(
        environment.isEmpty
            ? 'API_BASE_URL is required, and no .env entries were loaded. '
                  'Ensure .env is bundled in assets or pass '
                  '--dart-define=API_BASE_URL=<origin>.'
            : 'API_BASE_URL is required. Set it in .env or pass '
                  '--dart-define=API_BASE_URL=<origin>.',
      );
    }

    try {
      return _resolveOrigin(rawUrl);
    } on FormatException catch (error) {
      throw ConfigurationException(error.message);
    }
  }

  Uri get webSocketBaseUri {
    final uri = apiBaseUri;
    return uri.replace(scheme: uri.scheme == 'https' ? 'wss' : 'ws');
  }

  Uri _resolveOrigin(String rawUrl) => resolveMobileApiBaseUri(
    rawUrl: rawUrl,
    allowInsecureHttp: allowInsecureHttp,
    isAndroid: isAndroid,
    isPhysicalDevice: isPhysicalDevice,
    usesAdbReverse: usesAdbReverse,
    androidEmulatorLoopbackHost: value('ANDROID_EMULATOR_LOOPBACK_HOST'),
  );

  bool flag(String key, {bool defaultValue = false}) {
    final configured = value(key);
    if (configured == null || configured.trim().isEmpty) {
      return defaultValue;
    }
    return configured.trim().toLowerCase() == 'true';
  }

  String? value(String key) {
    final buildValue = buildValues[key];
    if (buildValue != null && buildValue.trim().isNotEmpty) {
      return buildValue;
    }
    return environment[key];
  }
}
