import 'package:foundation/src/errors/exceptions.dart';
import 'package:foundation/src/network/api_base_uri.dart';

/// Applications provide the values loaded from their own bundled `.env` asset
/// and any build-time `--dart-define` overrides. Keeping the source outside
/// this package lets the shared package remain reusable by Passenger, Driver,
/// and tests.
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

  /// The address people can write to for help, or null when none is set or
  /// it is not a plausible email address.
  String? get supportEmail {
    final email = value('SUPPORT_EMAIL')?.trim() ?? '';
    final plausible = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    return plausible ? email : null;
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
      return resolveMobileApiBaseUri(
        rawUrl: rawUrl,
        allowInsecureHttp: allowInsecureHttp,
        isAndroid: isAndroid,
        isPhysicalDevice: isPhysicalDevice,
        usesAdbReverse: usesAdbReverse,
        androidEmulatorLoopbackHost: value('ANDROID_EMULATOR_LOOPBACK_HOST'),
      );
    } on FormatException catch (error) {
      throw ConfigurationException(error.message);
    }
  }

  Uri get webSocketBaseUri {
    final uri = apiBaseUri;
    return uri.replace(scheme: uri.scheme == 'https' ? 'wss' : 'ws');
  }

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
