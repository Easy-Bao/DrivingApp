import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext capturedContext;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    return capturedContext;
  }

  testWidgets('uses the native inverse surface for every tone', (tester) async {
    final context = await pumpHost(tester);
    final colors = AppTheme.main.colorScheme;

    for (final tone in AppSnackBarTone.values) {
      AppSnackBar.show(context, 'Saved.', tone: tone);
      await tester.pumpAndSettle();
      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snackBar.backgroundColor, colors.inverseSurface);
      expect(snackBar.behavior, SnackBarBehavior.floating);
      expect(find.byType(Icon), findsNothing);
      final text = tester.widget<Text>(find.text('Saved.'));
      expect(text.style?.color, colors.onInverseSurface);
    }
  });

  testWidgets('keeps errors and warnings on screen a little longer', (
    tester,
  ) async {
    final context = await pumpHost(tester);

    AppSnackBar.show(context, 'Saved.');
    await tester.pumpAndSettle();
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).duration,
      AppSnackBar.defaultDuration,
    );

    AppSnackBar.show(context, 'Unable to save.', isError: true);
    await tester.pumpAndSettle();
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).duration,
      AppSnackBar.errorDuration,
    );
    expect(find.text('Saved.'), findsNothing);
  });

  testWidgets('extends duration for actions and omits null-callback actions', (
    tester,
  ) async {
    final context = await pumpHost(tester);
    var undone = false;

    AppSnackBar.show(
      context,
      'Notification deleted.',
      tone: AppSnackBarTone.info,
      actionLabel: 'Undo',
      onAction: () => undone = true,
    );
    await tester.pumpAndSettle();

    final withAction = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(withAction.duration, AppSnackBar.actionDuration);
    expect(withAction.duration, const Duration(seconds: 5));
    expect(withAction.persist, isFalse);
    expect(withAction.action, isNotNull);
    expect(
      withAction.action!.textColor,
      AppTheme.main.colorScheme.inversePrimary,
    );

    await tester.tap(find.text('Undo'));
    expect(undone, isTrue);

    AppSnackBar.show(context, 'Saved.', actionLabel: 'Undo');
    await tester.pumpAndSettle();

    final withoutCallback = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(withoutCallback.duration, AppSnackBar.defaultDuration);
    expect(withoutCallback.persist, isFalse);
    expect(withoutCallback.action, isNull);
  });

  testWidgets(
    'automatically dismisses action snack bars after 5 seconds without manual swipe',
    (tester) async {
      final context = await pumpHost(tester);

      AppSnackBar.show(
        context,
        'Notification deleted.',
        tone: AppSnackBarTone.info,
        actionLabel: 'Undo',
        onAction: () {},
      );
      await tester.pumpAndSettle();

      expect(find.text('Notification deleted.'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Notification deleted.'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text('Notification deleted.'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    },
  );
}
