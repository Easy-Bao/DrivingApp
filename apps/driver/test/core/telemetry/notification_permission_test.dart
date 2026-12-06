import 'package:driver/src/core/telemetry/notification_permission.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('easyride/driver_alerts');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('asks the platform and reports its answer', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return false;
    });

    expect(await NotificationPermission.request(), isFalse);
    expect(calls, ['requestNotificationPermission']);
  });

  test('treats a platform without the prompt as allowed', () async {
    expect(await NotificationPermission.request(), isTrue);
  });

  test('treats a failed prompt as allowed so going online continues', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'unavailable'),
    );

    expect(await NotificationPermission.request(), isTrue);
  });
}
