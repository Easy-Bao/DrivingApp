import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:passenger/src/features/auth/presentation/bloc/sign_in/sign_in_bloc.dart';
import 'package:passenger/src/features/auth/presentation/pages/sign_in_page.dart';

class _AuthRepository extends Mock implements AuthRepository {}

void main() {
  setUpAll(() async {
    final loader = FontLoader('packages/design_system/ProductSans');
    for (final name in ['Regular', 'Bold']) {
      loader.addFont(
        File('../../packages/design_system/assets/fonts/Product_Sans_$name.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    }
    await loader.load();
  });

  for (final (size, bars) in const [
    (Size(360, 640), EdgeInsets.only(top: 24)),
    (Size(360, 740), EdgeInsets.only(top: 24, bottom: 24)),
    (Size(360, 800), EdgeInsets.only(top: 28, bottom: 48)),
    (Size(393, 852), EdgeInsets.only(top: 32, bottom: 24)),
    (Size(412, 915), EdgeInsets.only(top: 32, bottom: 24)),
  ]) {
    testWidgets('sign in fits a $size screen without scrolling', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      final insets = FakeViewPadding(top: bars.top, bottom: bars.bottom);
      tester.view.padding = insets;
      tester.view.viewPadding = insets;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: SignInPage(signInBloc: SignInBloc(_AuthRepository())),
        ),
      );
      await tester.pumpAndSettle();

      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.maxScrollExtent, 0);
      expect(tester.takeException(), isNull);
    });
  }
}
