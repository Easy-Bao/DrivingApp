import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

typedef NavigationUrlLauncher = Future<bool> Function(Uri uri);

class NavigationHandoff {
  NavigationHandoff({NavigationUrlLauncher? launcher, this._platform})
    : _launcher = launcher ?? _launchExternally;

  final NavigationUrlLauncher _launcher;
  final TargetPlatform? _platform;

  List<Uri> candidates(double latitude, double longitude) {
    final destination = '$latitude,$longitude';
    final directions = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': destination,
      'travelmode': 'driving',
    });
    return switch (_platform ?? defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => [
        Uri.https('maps.apple.com', '/', {'daddr': destination, 'dirflg': 'd'}),
        directions,
      ],
      TargetPlatform.android => [
        Uri.parse('google.navigation:q=$destination&mode=d'),
        directions,
      ],
      _ => [directions],
    };
  }

  Future<bool> navigateTo(double latitude, double longitude) async {
    for (final uri in candidates(latitude, longitude)) {
      try {
        if (await _launcher(uri)) return true;
      } catch (error, stackTrace) {
        developer.log(
          'Unable to open navigation with ${uri.scheme}.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    return false;
  }

  static Future<bool> _launchExternally(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);
}
