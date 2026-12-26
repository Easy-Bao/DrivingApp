import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/session/storage_keys.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  testWidgets('keeps iPhone tokens on the device that signed in', (
    tester,
  ) async {
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    final accessibility = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      final arguments = call.arguments as Map<Object?, Object?>;
      final options = arguments['options']! as Map<Object?, Object?>;
      accessibility.add(options['accessibility']);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    await SessionStore().saveToken('access');
    await SessionStore().readToken();

    expect(accessibility, [
      'first_unlock_this_device',
      'first_unlock_this_device',
    ]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  late MockFlutterSecureStorage storage;
  late SessionStore sessionStore;
  late Map<String, String> stored;

  setUp(() {
    storage = MockFlutterSecureStorage();
    sessionStore = SessionStore(storage: storage);
    stored = {};
    when(
      () => storage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((call) async {
      stored[call.namedArguments[#key] as String] =
          call.namedArguments[#value] as String;
    });
    when(() => storage.read(key: any(named: 'key')))
        .thenAnswer((call) async => stored[call.namedArguments[#key]]);
    when(() => storage.readAll()).thenAnswer((_) async => Map.of(stored));
    when(() => storage.delete(key: any(named: 'key'))).thenAnswer((call) async {
      stored.remove(call.namedArguments[#key]);
    });
  });

  test('remembered sessions survive a new session store', () async {
    await sessionStore.configurePersistence(rememberMe: true);
    await sessionStore.saveToken('access');
    await sessionStore.saveRefreshToken('refresh');
    await sessionStore.savePassengerId('42');
    await sessionStore.saveProfile('42', {'name': 'Remembered Passenger'});
    final reopened = SessionStore(storage: storage);
    expect(await reopened.readToken(), 'access');
    expect(await reopened.readRefreshToken(), 'refresh');
    expect(await reopened.readPassengerId(), '42');
    expect(await reopened.readProfile('42'), {'name': 'Remembered Passenger'});
  });

  test('unchecked sessions and refreshed tokens stay in memory only', () async {
    await sessionStore.saveToken('previous-access');
    await sessionStore.saveRefreshToken('previous-refresh');
    await sessionStore.savePassengerId('previous-user');
    await sessionStore.configurePersistence(rememberMe: false);
    await sessionStore.saveToken('access');
    await sessionStore.saveRefreshToken('refresh');
    await sessionStore.savePassengerId('42');
    await sessionStore.saveActiveRideId('ride-1');
    await sessionStore.saveProfile('42', {'name': 'Temporary Passenger'});
    await sessionStore.saveToken('rotated-access');
    await sessionStore.saveRefreshToken('rotated-refresh');

    expect(await sessionStore.readToken(), 'rotated-access');
    expect(await sessionStore.readRefreshToken(), 'rotated-refresh');
    expect(await sessionStore.readPassengerId(), '42');
    expect(await sessionStore.readActiveRideId(), 'ride-1');
    expect(await sessionStore.readProfile('42'), {
      'name': 'Temporary Passenger',
    });
    expect(stored, isEmpty);
    final reopened = SessionStore(storage: storage);
    expect(await reopened.readToken(), isNull);
    expect(await reopened.readRefreshToken(), isNull);
    expect(await reopened.readPassengerId(), isNull);
    expect(await reopened.readProfile('42'), isEmpty);

    await sessionStore.clearAll();
    expect(await sessionStore.readToken(), isNull);
    expect(await sessionStore.readRefreshToken(), isNull);
    expect(await sessionStore.readPassengerId(), isNull);
  });

  test('clears only passenger-owned session keys', () async {
    await sessionStore.clearAll();

    for (final key in const [
      StorageKeys.accessToken,
      StorageKeys.refreshToken,
      StorageKeys.driverId,
      StorageKeys.passengerId,
      StorageKeys.activeRideId,
    ]) {
      verify(() => storage.delete(key: key)).called(1);
    }
    verifyNever(() => storage.deleteAll());
  });

  test('keeps the active ride out of a later account session', () async {
    await sessionStore.clearAll();

    verify(() => storage.delete(key: StorageKeys.activeRideId)).called(1);
  });

  test(
    'clears all ride read markers but keeps unrelated secure keys',
    () async {
      stored['unrelated'] = 'kept';
      final readAt = DateTime.utc(2026, 9, 18);
      await sessionStore.saveChatReadAt('ride-1', readAt);
      await sessionStore.saveChatReadAt('ride-2', readAt);

      await sessionStore.clearAll();

      expect(stored, {'unrelated': 'kept'});
    },
  );

  test('persists and restores a chat read timestamp per ride', () async {
    final readAt = DateTime.utc(2026, 9, 18, 12, 30);
    when(
      () => storage.write(
        key: StorageKeys.chatReadAt('ride-7'),
        value: readAt.toIso8601String(),
      ),
    ).thenAnswer((_) async {});
    when(() => storage.read(key: StorageKeys.chatReadAt('ride-7')))
        .thenAnswer((_) async => readAt.toIso8601String());

    await sessionStore.saveChatReadAt('ride-7', readAt);
    final restored = await sessionStore.readChatReadAt('ride-7');

    expect(restored, readAt);
  });

  test(
    'saves an ambiguous booking request and cancellation intent together',
    () async {
      await sessionStore.savePendingBidSessionCreation(
        idempotencyKey: 'retry-key-12345678',
        requestPayload: '{"pickup_name":"Pickup"}',
      );
      await sessionStore.requestPendingBidSessionCancellation();
      await sessionStore.attachPendingBidSessionId('request-31');

      final restored = await SessionStore(storage: storage)
          .readPendingBidSessionCreation();

      expect(restored?.idempotencyKey, 'retry-key-12345678');
      expect(restored?.requestPayload, '{"pickup_name":"Pickup"}');
      expect(restored?.cancelRequested, isTrue);
      expect(restored?.sessionId, 'request-31');
      expect(stored.keys, contains(StorageKeys.pendingBidSessionCreation));
      expect(
        stored.keys,
        isNot(contains('pending_bid_session_idempotency_key')),
      );
      expect(stored.keys, isNot(contains('pending_bid_session_payload')));
    },
  );

  group('pending booking request', () {
    test('round-trips, records cancellation, and attaches a session', () async {
      await sessionStore.savePendingBidSessionCreation(
        idempotencyKey: 'key-1',
        requestPayload: '{"fare":50}',
      );

      expect(await sessionStore.readPendingBidSessionCreation(), (
        idempotencyKey: 'key-1',
        requestPayload: '{"fare":50}',
        cancelRequested: false,
        sessionId: null,
      ));

      await sessionStore.attachPendingBidSessionId(' session-9 ');
      await sessionStore.requestPendingBidSessionCancellation();

      expect(await sessionStore.readPendingBidSessionCreation(), (
        idempotencyKey: 'key-1',
        requestPayload: '{"fare":50}',
        cancelRequested: true,
        sessionId: 'session-9',
      ));
    });

    test('reports a saved request that is missing fields', () async {
      stored[StorageKeys.pendingBidSessionCreation] = '{"idempotency_key":""}';

      expect(
        sessionStore.readPendingBidSessionCreation(),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects a session ID that is not text', () async {
      stored[StorageKeys.pendingBidSessionCreation] =
          '{"idempotency_key":"k","request_payload":"p","session_id":7}';

      expect(
        sessionStore.readPendingBidSessionCreation(),
        throwsA(isA<FormatException>()),
      );
    });

    test('ignores a blank cancellation session ID', () async {
      await sessionStore.savePendingBidSessionCancellationId('  ');

      expect(await sessionStore.readPendingBidSessionCancellationId(), isNull);
      expect(stored, isEmpty);
    });
  });

  test('clears the active ride instead of saving a blank ID', () async {
    var cleared = 0;
    sessionStore.onActiveRideCleared = () => cleared++;
    await sessionStore.saveActiveRideId('ride-1');

    await sessionStore.saveActiveRideId('');

    expect(stored.containsKey(StorageKeys.activeRideId), isFalse);
    expect(cleared, 1);
  });
}
