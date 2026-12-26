import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_pages/shared_pages.dart';

const _failure = 'This page could not be opened. Please try again later.';

Future<void> _open(
  WidgetTester tester, {
  required Uri? website,
  required Future<bool> Function(Uri uri) launch,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.main,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => openAppWebsitePage(
              context,
              page: AppWebsitePage.terms,
              website: website,
              launch: launch,
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pump();
}

void main() {
  final website = Uri.parse('https://rides.example.test');

  test('each page has its own address on the website', () {
    expect(
      {
        for (final page in AppWebsitePage.values)
          page: page.on(website).toString(),
      },
      {
        AppWebsitePage.terms: 'https://rides.example.test/terms',
        AppWebsitePage.privacy: 'https://rides.example.test/privacy',
        AppWebsitePage.passengerHelp: 'https://rides.example.test/help',
        AppWebsitePage.driverHelp: 'https://rides.example.test/help#drivers',
      },
    );
  });

  testWidgets('opens the page and stays quiet', (tester) async {
    final opened = <Uri>[];
    await _open(
      tester,
      website: website,
      launch: (uri) async {
        opened.add(uri);
        return true;
      },
    );

    expect(opened, [Uri.parse('https://rides.example.test/terms')]);
    expect(find.text(_failure), findsNothing);
  });

  testWidgets('says so when the page cannot be opened', (tester) async {
    await _open(tester, website: website, launch: (_) async => false);
    expect(find.text(_failure), findsOneWidget);
  });

  testWidgets('says so when the phone reports an error', (tester) async {
    await _open(
      tester,
      website: website,
      launch: (_) async => throw PlatformException(code: 'no-browser'),
    );
    expect(find.text(_failure), findsOneWidget);
  });

  testWidgets('says so when no website address is set', (tester) async {
    var launched = false;
    await _open(tester, website: null, launch: (_) async => launched = true);
    expect(launched, isFalse);
    expect(find.text(_failure), findsOneWidget);
  });
}
