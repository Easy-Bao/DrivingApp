import 'dart:io';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final font = _TrueTypeFont(
    File('assets/fonts/AppIcons.ttf').readAsBytesSync(),
  );

  test(
    'every categorized SVG source has a constant and every constant a source',
    () {
      final rootDir = Directory('icons');
      final uncategorized = rootDir
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.svg'))
          .toList();
      expect(
        uncategorized,
        isEmpty,
        reason: 'SVGs must live under category folders',
      );

      final byCategory = <String, List<String>>{};
      final allSources = <String>[];

      for (final entity in rootDir.listSync().whereType<Directory>()) {
        final category = entity.uri.pathSegments
            .where((segment) => segment.isNotEmpty)
            .last;
        final names =
            entity
                .listSync()
                .whereType<File>()
                .where((file) => file.path.endsWith('.svg'))
                .map(
                  (file) => file.uri.pathSegments.last.replaceAll('.svg', ''),
                )
                .toList()
              ..sort();
        byCategory[category] = names;
        allSources.addAll(names);
      }

      allSources.sort();
      expect(AppIcons.all.keys.toList()..sort(), allSources);
      expect(
        AppIcons.categories.keys.toList()..sort(),
        byCategory.keys.toList()..sort(),
      );

      for (final MapEntry(key: category, value: expectedNames)
          in byCategory.entries) {
        expect(
          AppIcons.categories[category]!.keys.toList()..sort(),
          expectedNames,
          reason: 'category $category mismatch',
        );
      }
    },
  );

  test(
    'every primary and duotone secondary constant maps to a drawn glyph',
    () {
      for (final MapEntry(key: name, value: icon) in AppIcons.all.entries) {
        expect(icon.fontFamily, AppIcons.fontFamily, reason: name);
        expect(icon.fontPackage, AppIcons.fontPackage, reason: name);

        final primaryGlyph = font.glyphFor(icon.codePoint);
        expect(primaryGlyph, isNot(0), reason: '$name has no primary glyph');
        expect(font.hasOutline(primaryGlyph), isTrue, reason: '$name is empty');

        final secondary = AppIcons.secondaryOf(icon);
        if (secondary != null) {
          expect(
            secondary.fontFamily,
            AppIcons.fontFamily,
            reason: '$name secondary family',
          );
          expect(
            secondary.fontPackage,
            AppIcons.fontPackage,
            reason: '$name secondary package',
          );
          final secondaryGlyph = font.glyphFor(secondary.codePoint);
          expect(
            secondaryGlyph,
            isNot(0),
            reason: '$name has no secondary glyph',
          );
          expect(
            font.hasOutline(secondaryGlyph),
            isTrue,
            reason: '$name secondary glyph is empty',
          );
        }
      }
    },
  );

  test('glyphs fill the em box like other icon fonts', () {
    expect(font.unitsPerEm, 960);
    expect(font.ascent, 960);
    expect(font.descent, 0);
  });
}

final class _TrueTypeFont {
  _TrueTypeFont(Uint8List bytes) : _data = ByteData.sublistView(bytes) {
    final tableCount = _data.getUint16(4);
    for (var i = 0; i < tableCount; i++) {
      final record = 12 + i * 16;
      final tag = String.fromCharCodes(bytes.sublist(record, record + 4));
      _tables[tag] = _data.getUint32(record + 8);
    }
  }

  final ByteData _data;
  final Map<String, int> _tables = {};

  int get unitsPerEm => _data.getUint16(_tables['head']! + 18);
  int get ascent => _data.getInt16(_tables['hhea']! + 4);
  int get descent => _data.getInt16(_tables['hhea']! + 6);

  int glyphFor(int codePoint) {
    final cmap = _tables['cmap']!;
    final subtableCount = _data.getUint16(cmap + 2);
    for (var i = 0; i < subtableCount; i++) {
      final record = cmap + 4 + i * 8;
      final subtable = cmap + _data.getUint32(record + 4);
      if (_data.getUint16(subtable) == 4) {
        return _format4Glyph(subtable, codePoint);
      }
    }
    return 0;
  }

  int _format4Glyph(int subtable, int codePoint) {
    final segments = _data.getUint16(subtable + 6) ~/ 2;
    final ends = subtable + 14;
    final starts = ends + segments * 2 + 2;
    final deltas = starts + segments * 2;
    final rangeOffsets = deltas + segments * 2;
    for (var i = 0; i < segments; i++) {
      if (codePoint > _data.getUint16(ends + i * 2)) continue;
      final start = _data.getUint16(starts + i * 2);
      if (codePoint < start) return 0;
      final delta = _data.getInt16(deltas + i * 2);
      final rangeOffsetAt = rangeOffsets + i * 2;
      final rangeOffset = _data.getUint16(rangeOffsetAt);
      if (rangeOffset == 0) return (codePoint + delta) & 0xFFFF;
      final glyph = _data.getUint16(
        rangeOffsetAt + rangeOffset + (codePoint - start) * 2,
      );
      return glyph == 0 ? 0 : (glyph + delta) & 0xFFFF;
    }
    return 0;
  }

  bool hasOutline(int glyph) {
    final longOffsets = _data.getInt16(_tables['head']! + 50) == 1;
    final loca = _tables['loca']!;
    int offsetOf(int index) => longOffsets
        ? _data.getUint32(loca + index * 4)
        : _data.getUint16(loca + index * 2) * 2;
    return offsetOf(glyph + 1) > offsetOf(glyph);
  }
}
