import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/navigation_observer.dart';

void main() {
  test(
    'AppNavigationObserver emits pop/removal events and closes cleanly',
    () async {
      final observer = AppNavigationObserver();
      var popCount = 0;
      final sub = observer.routePopEvents.listen((_) => popCount++);

      final routeA = MaterialPageRoute<void>(builder: (_) => const SizedBox());
      final routeB = MaterialPageRoute<void>(builder: (_) => const SizedBox());

      observer.didPop(routeB, routeA);
      expect(popCount, 1);

      observer.didRemove(routeB, routeA);
      expect(popCount, 2);

      await observer.dispose();
      expect(popCount, 2);

      observer.didPop(routeA, null);
      observer.didRemove(routeA, null);
      expect(popCount, 2);

      await sub.cancel();
    },
  );

  test('closing a dialog or sheet is not reported', () async {
    final observer = AppNavigationObserver();
    addTearDown(observer.dispose);
    var popCount = 0;
    final sub = observer.routePopEvents.listen((_) => popCount++);
    addTearDown(sub.cancel);
    final page = MaterialPageRoute<void>(builder: (_) => const SizedBox());
    final dialog = RawDialogRoute<void>(
      pageBuilder: (_, _, _) => const SizedBox(),
    );

    observer.didPop(dialog, page);
    observer.didRemove(dialog, page);

    expect(popCount, 0);
  });
}
