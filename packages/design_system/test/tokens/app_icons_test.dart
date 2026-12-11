import 'dart:io';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final font = _TrueTypeFont(
    File('assets/fonts/AppIcons.ttf').readAsBytesSync(),
  );

  test('every icon source has a constant and every constant a source', () {
    final sources =
        Directory('icons')
            .listSync()
            .whereType<File>()
            .where((file) => file.path.endsWith('.svg'))
            .map((file) => file.uri.pathSegments.last.replaceAll('.svg', ''))
            .toList()
          ..sort();

    expect(AppIcons.all.keys.toList()..sort(), sources);
  });

  test('every constant points at a drawn glyph in the bundled font', () {
    for (final MapEntry(key: name, value: icon) in AppIcons.all.entries) {
      expect(icon.fontFamily, AppIcons.fontFamily, reason: name);
      expect(icon.fontPackage, 'design_system', reason: name);
      final glyph = font.glyphFor(icon.codePoint);
      expect(glyph, isNot(0), reason: '$name has no glyph');
      expect(font.hasOutline(glyph), isTrue, reason: '$name is empty');
    }
  });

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
