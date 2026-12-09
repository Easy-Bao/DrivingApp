import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_avatar.dart';

void main() {
  final photo = AvatarImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    ),
    version: 1,
  );

  Uint8List? extractMemoryImageBytes(WidgetTester tester) {
    final image = tester.widget<Image>(find.byType(Image));
    final provider = image.image;
    if (provider is ResizeImage) {
      final inner = provider.imageProvider;
      if (inner is MemoryImage) return inner.bytes;
    }
    if (provider is MemoryImage) return provider.bytes;
    return null;
  }

  testWidgets('ProfileAvatar draws the photo bytes it is given', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: ProfileAvatar(initials: 'JD', image: photo),
        ),
      ),
    );

    expect(identical(extractMemoryImageBytes(tester), photo.bytes), isTrue);
  });

  testWidgets('ProfileAvatar shows initials without a photo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: const Scaffold(body: ProfileAvatar(initials: 'AB')),
      ),
    );

    expect(find.byType(Image), findsNothing);
    expect(find.text('AB'), findsOneWidget);
  });

  testWidgets('ProfileAvatar wraps circle in Hero gated by reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: const Scaffold(
          body: ProfileAvatar(initials: 'AB', heroTag: 'profile-avatar-tag'),
        ),
      ),
    );

    expect(find.byType(Hero), findsOneWidget);
    expect(tester.widget<Hero>(find.byType(Hero)).tag, 'profile-avatar-tag');
    expect(tester.widget<HeroMode>(find.byType(HeroMode)).enabled, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: ProfileAvatar(initials: 'AB', heroTag: 'profile-avatar-tag'),
          ),
        ),
      ),
    );

    expect(tester.widget<HeroMode>(find.byType(HeroMode)).enabled, isFalse);
  });

  testWidgets(
    'hero flight scales the initials with the avatar instead of jumping size',
    (tester) async {
      const tag = 'avatar-hero-test';
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          navigatorKey: navigatorKey,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: ProfileAvatar(initials: 'JD', size: 60, heroTag: tag),
            ),
          ),
        ),
      );
      final sourceTextHeight = tester.getRect(find.text('JD')).height;

      unawaited(
        navigatorKey.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(
              body: Center(
                child: ProfileAvatar(initials: 'JD', size: 96, heroTag: tag),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final flyingText = find.text('JD').last;
      expect(tester.getRect(flyingText).height, closeTo(sourceTextHeight, 1.5));

      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('JD')).height,
        greaterThan(sourceTextHeight),
      );
    },
  );
}
