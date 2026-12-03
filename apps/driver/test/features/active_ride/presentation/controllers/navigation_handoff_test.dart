import 'package:driver/src/features/active_ride/presentation/controllers/navigation_handoff.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starts Google Maps driving navigation on Android', () async {
    final opened = <Uri>[];
    final handoff = NavigationHandoff(
      platform: TargetPlatform.android,
      launcher: (uri) async {
        opened.add(uri);
        return true;
      },
    );

    expect(await handoff.navigateTo(7.828, 123.434), isTrue);
    expect(opened, [Uri.parse('google.navigation:q=7.828,123.434&mode=d')]);
  });

  test('falls back to a directions link when the app is missing', () async {
    final opened = <Uri>[];
    final handoff = NavigationHandoff(
      platform: TargetPlatform.android,
      launcher: (uri) async {
        opened.add(uri);
        if (uri.scheme == 'google.navigation') throw StateError('no app');
        return true;
      },
    );

    expect(await handoff.navigateTo(7.828, 123.434), isTrue);
    expect(opened.last.host, 'www.google.com');
    expect(opened.last.queryParameters, {
      'api': '1',
      'destination': '7.828,123.434',
      'travelmode': 'driving',
    });
  });

  test('opens Apple Maps driving directions on iOS', () {
    final handoff = NavigationHandoff(platform: TargetPlatform.iOS);
    final first = handoff.candidates(7.828, 123.434).first;

    expect(first.host, 'maps.apple.com');
    expect(first.queryParameters, {'daddr': '7.828,123.434', 'dirflg': 'd'});
  });

  test('reports failure when no link opens', () async {
    final handoff = NavigationHandoff(
      platform: TargetPlatform.android,
      launcher: (_) async => false,
    );

    expect(await handoff.navigateTo(7.828, 123.434), isFalse);
  });
}
