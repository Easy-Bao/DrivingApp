import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

typedef NavigationUrlLauncher = Future<bool> Function(Uri uri);

/// Hands a trip destination to the phone's turn-by-turn navigation app.
///
/// Android first asks Google Maps to start driving navigation directly and
/// falls back to a directions link that any maps app or browser can open. iOS
/// opens Apple Maps driving directions.
class NavigationHandoff {
  NavigationHandoff({NavigationUrlLauncher? launcher, this._platform})
    : _launcher = launcher ?? _launchExternally;

  final NavigationUrlLauncher _launcher;
  final TargetPlatform? _platform;

  /// The links tried in order for [latitude], [longitude].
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

  /// Opens navigation to the destination. Returns false when no link opened.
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
