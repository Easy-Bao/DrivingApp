import 'package:driver/src/core/session/session_state_reset.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('runs every step even when one fails', () async {
    final ran = <String>[];
    final reset = SessionStateReset([
      () => ran.add('maps'),
      () => throw StateError('dashboard unavailable'),
      () async => ran.add('account'),
    ]);

    await reset.run();

    expect(ran, ['maps', 'account']);
  });

  test('stops running a step once its owner removes it', () async {
    var rideResets = 0;
    final reset = SessionStateReset();
    final remove = reset.add(() => rideResets++);

    await reset.run();
    remove();
    await reset.run();

    expect(rideResets, 1);
  });
}
