import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('returns true on confirm and false on cancel', (tester) async {
    bool? lastResult;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                lastResult = await showAppConfirmDialog(
                  context,
                  title: 'Log out?',
                  message: 'You will need to sign in again.',
                  confirmLabel: 'Log out',
                  cancelLabel: 'Cancel',
                  icon: LucideIcons.log_out,
                  tone: AppConfirmDialogTone.destructive,
                  isDestructive: true,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Log out?'), findsOneWidget);
    final confirmButton = tester.widget<FilledButton>(
      find.byType(FilledButton),
    );
    expect(
      confirmButton.style?.backgroundColor?.resolve({}),
      AppTheme.main.colorScheme.error,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(lastResult, isFalse);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(lastResult, isTrue);
  });

  testWidgets('blocks back dismissal when barrierDismissible is false', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                unawaited(
                  showAppConfirmDialog(
                    context,
                    title: 'Trip canceled',
                    message: 'This trip is no longer active.',
                    confirmLabel: 'Back to dispatch',
                    barrierDismissible: false,
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final popScope = tester.widget<PopScope>(
      find.descendant(
        of: find.byType(AppConfirmDialog),
        matching: find.byType(PopScope),
      ),
    );
    expect(popScope.canPop, isFalse);
  });

  testWidgets(
    'stacks dialog actions before long labels wrap on narrow screens',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: AppConfirmDialog(
              title: 'Cancel driver search?',
              message: 'You can search again whenever you are ready.',
              confirmLabel: 'Cancel search',
              cancelLabel: 'Keep searching',
              onConfirm: () {},
              onCancel: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final confirmRect = tester.getRect(find.byType(FilledButton));
      final cancelRect = tester.getRect(find.byType(OutlinedButton));
      expect(confirmRect.bottom, lessThanOrEqualTo(cancelRect.top));
      expect(confirmRect.width, closeTo(cancelRect.width, 1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('scrolls cleanly on compact viewports at 2.0x text scale', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: AppConfirmDialog(
              title: 'Discard unsaved changes?',
              message:
                  'Your edits to your profile details have not been saved yet.',
              confirmLabel: 'Discard changes',
              cancelLabel: 'Keep editing',
              onConfirm: () {},
              onCancel: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'keeps dialog button labels on one line without heavy bold weights across phone widths',
    (tester) async {
      final scenarios = [
        (width: 360.0, confirm: 'Cancel search', cancel: 'Keep searching'),
        (width: 390.0, confirm: 'Cancel request', cancel: 'Keep waiting'),
        (width: 412.0, confirm: 'View request', cancel: 'Dismiss'),
      ];

      for (final scenario in scenarios) {
        await tester.binding.setSurfaceSize(Size(scenario.width, 800));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.main,
            home: Scaffold(
              body: AppConfirmDialog(
                title: 'Cancel driver search?',
                message: 'You will stop looking for nearby drivers.',
                confirmLabel: scenario.confirm,
                cancelLabel: scenario.cancel,
                onConfirm: () {},
                onCancel: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final titleText = tester.widget<Text>(
          find.text('Cancel driver search?'),
        );
        expect(titleText.style?.fontWeight, FontWeight.w600);

        final confirmButton = tester.widget<FilledButton>(
          find.byType(FilledButton),
        );
        final cancelButton = tester.widget<OutlinedButton>(
          find.byType(OutlinedButton),
        );
        expect(
          confirmButton.style?.textStyle?.resolve({})?.fontWeight,
          FontWeight.w500,
        );
        expect(
          cancelButton.style?.textStyle?.resolve({})?.fontWeight,
          FontWeight.w500,
        );

        final confirmParagraph = tester.renderObject<RenderParagraph>(
          find.text(scenario.confirm),
        );
        final cancelParagraph = tester.renderObject<RenderParagraph>(
          find.text(scenario.cancel),
        );
        expect(
          confirmParagraph
              .getBoxesForSelection(
                TextSelection(
                  baseOffset: 0,
                  extentOffset: scenario.confirm.length,
                ),
              )
              .length,
          1,
        );
        expect(
          cancelParagraph
              .getBoxesForSelection(
                TextSelection(
                  baseOffset: 0,
                  extentOffset: scenario.cancel.length,
                ),
              )
              .length,
          1,
        );
      }

      addTearDown(() => tester.binding.setSurfaceSize(null));
    },
  );

  testWidgets('preserves caller-local Theme and SafeArea in root dialog', (
    tester,
  ) async {
    const localPrimary = Color(0xFF123456);
    final localTheme = AppTheme.main.copyWith(
      colorScheme: AppTheme.main.colorScheme.copyWith(primary: localPrimary),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Theme(
          data: localTheme,
          child: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  unawaited(
                    showAppConfirmDialog(
                      context,
                      title: 'Confirm action',
                      message: 'Keep going?',
                      confirmLabel: 'Continue',
                      useRootNavigator: true,
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(
      find.ancestor(
        of: find.byType(AppConfirmDialog),
        matching: find.byType(SafeArea),
      ),
      findsOneWidget,
    );
    final confirmButton = tester.widget<FilledButton>(
      find.byType(FilledButton),
    );
    expect(confirmButton.style?.backgroundColor?.resolve({}), localPrimary);
  });
}
