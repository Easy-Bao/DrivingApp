import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  final scheme = AppTheme.main.colorScheme;
  const semantic = AppSemanticColors.defaults;
  final surfaces = <String, Color>{
    'surface': scheme.surface,
    'surfaceContainerLowest': scheme.surfaceContainerLowest,
    'surfaceContainerLow': scheme.surfaceContainerLow,
    'surfaceContainer': scheme.surfaceContainer,
    'surfaceContainerHigh': scheme.surfaceContainerHigh,
    'surfaceContainerHighest': scheme.surfaceContainerHighest,
  };

  final textColors = <String, Color>{
    'onSurface': scheme.onSurface,
    'onSurfaceVariant': scheme.onSurfaceVariant,
    'error': scheme.error,
    'success': semantic.success,
    'warning': semantic.warning,
    'info': semantic.info,
    'offline': semantic.offline,
  };

  for (final text in textColors.entries) {
    for (final surface in surfaces.entries) {
      test('${text.key} text is readable on ${surface.key}', () {
        expect(_contrast(text.value, surface.value), greaterThanOrEqualTo(4.5));
      });
    }
  }

  for (final surface in surfaces.entries) {
    test('rating stars stand out on ${surface.key}', () {
      expect(
        _contrast(semantic.rating, surface.value),
        greaterThanOrEqualTo(3),
      );
    });
  }

  final filled = <String, (Color, Color)>{
    'onError on error': (scheme.onError, scheme.error),
    'onSuccess on success': (semantic.onSuccess, semantic.success),
    'onWarning on warning': (semantic.onWarning, semantic.warning),
    'onInfo on info': (semantic.onInfo, semantic.info),
    'onErrorContainer on errorContainer': (
      scheme.onErrorContainer,
      scheme.errorContainer,
    ),
  };
  for (final pair in filled.entries) {
    test('${pair.key} is readable', () {
      expect(
        _contrast(pair.value.$1, pair.value.$2),
        greaterThanOrEqualTo(4.5),
      );
    });
  }
}
