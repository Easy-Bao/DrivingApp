import 'package:driver/src/core/privacy/protected_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const channel = MethodChannel('easyride/driver_alerts');

  testWidgets('protects the screen until the last protected page closes', (
    tester,
  ) async {
    final calls = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add((call.method, call.arguments));
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    const first = ProtectedScreen(key: ValueKey(1), child: SizedBox());
    const second = ProtectedScreen(key: ValueKey(2), child: SizedBox());
    Widget stack(List<Widget> children) =>
        Stack(textDirection: TextDirection.ltr, children: children);

    await tester.pumpWidget(stack(const [first, second]));
    expect(calls, [('setScreenProtected', true)]);
    await tester.pumpWidget(stack(const [second]));
    expect(calls, hasLength(1));
    await tester.pumpWidget(stack(const []));
    expect(calls.last, ('setScreenProtected', false));
  });

  testWidgets('shows the page where the platform has no protection', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProtectedScreen(
        child: Text('Documents', textDirection: TextDirection.ltr),
      ),
    );

    expect(find.text('Documents'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
