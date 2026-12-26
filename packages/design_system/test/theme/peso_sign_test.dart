import 'dart:convert';

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _families = ['ProductSans', 'PesoSign'];

Future<void> _loadBundledFonts() async {
  final manifest = jsonDecode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final family = entry['family'] as String;
    if (!_families.contains(family)) continue;
    final loader = FontLoader('packages/design_system/$family');
    for (final font
        in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

Size _measure(String text, TextStyle? style) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: style?.copyWith(fontSize: 100, letterSpacing: 0),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final size = painter.size;
  painter.dispose();
  return size;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadBundledFonts);

  test('draws the peso sign with the bundled drawing in both weights', () {
    final text = AppTheme.main.textTheme;

    expect(_measure('₱', text.bodyMedium).width, closeTo(69.7, 0.5));
    expect(_measure('₱', text.titleLarge).width, closeTo(67.3, 0.5));
  });

  test('a price keeps the line height of plain numbers', () {
    final text = AppTheme.main.textTheme;

    for (final style in [text.bodyMedium, text.titleLarge]) {
      final natural = style?.copyWith(height: 0);
      expect(
        _measure('₱84.00', natural).height,
        _measure('84.00', natural).height,
      );
    }
  });
}
