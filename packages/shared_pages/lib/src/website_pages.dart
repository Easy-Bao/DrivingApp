import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

enum AppWebsitePage {
  terms('/terms'),
  privacy('/privacy'),
  passengerHelp('/help'),
  driverHelp('/help', fragment: 'drivers');

  const AppWebsitePage(this.path, {this.fragment});

  final String path;
  final String? fragment;

  Uri on(Uri website) => website.replace(path: path, fragment: fragment);
}

Future<void> openAppWebsitePage(
  BuildContext context, {
  required AppWebsitePage page,
  required Uri? website,
  Future<bool> Function(Uri uri) launch = _launchInAppBrowser,
}) async {
  var opened = false;
  if (website != null) {
    try {
      opened = await launch(page.on(website));
    } on PlatformException {
      opened = false;
    }
  }
  if (opened || !context.mounted) return;
  AppSnackBar.show(
    context,
    'This page could not be opened. Please try again later.',
    isError: true,
  );
}

Future<bool> _launchInAppBrowser(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.inAppBrowserView);
