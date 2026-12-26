import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/session/storage_keys.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  late SessionStore sessionService;

  setUp(() {
    storage = MockFlutterSecureStorage();
    sessionService = SessionStore(storage: storage);
    when(
      () => storage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});
    when(() => storage.delete(key: any(named: 'key'))).thenAnswer((_) async {});
  });

  test(
    'recognizes a persisted token and driver ID as an active session',
    () async {
      when(() => storage.read(key: StorageKeys.accessToken))
          .thenAnswer((_) async => 'jwt-token');
      when(() => storage.read(key: StorageKeys.driverId))
          .thenAnswer((_) async => 'driver-1');

      expect(await sessionService.hasValidSession(), isTrue);
    },
  );

  test('rejects an incomplete persisted session', () async {
    when(() => storage.read(key: StorageKeys.accessToken))
        .thenAnswer((_) async => 'jwt-token');
    when(() => storage.read(key: StorageKeys.driverId))
        .thenAnswer((_) async => '');

    expect(await sessionService.hasValidSession(), isFalse);
  });

  test('migrates profile details only for the matching driver', () async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.driverId: 'driver-1',
      StorageKeys.driverName: 'Cached Driver',
      'unrelated': 'kept',
    });
    final preferences = await SharedPreferences.getInstance();
    final session = SessionStore(storage: storage, preferences: preferences);
    when(() => storage.read(key: StorageKeys.driverProfile))
        .thenAnswer((_) async => null);
    when(() => storage.read(key: StorageKeys.driverId))
        .thenAnswer((_) async => 'driver-1');

    expect(
      (await session.readProfile('driver-1'))[StorageKeys.driverName],
      'Cached Driver',
    );
    expect(preferences.getKeys(), {'unrelated'});
    verify(
      () => storage.write(
        key: StorageKeys.driverProfile,
        value: any(named: 'value'),
      ),
    ).called(1);
    expect(await session.readProfile('driver-2'), isEmpty);
  });

  test('reads the vehicle type of the signed in driver only', () async {
    when(() => storage.read(key: StorageKeys.driverProfile)).thenAnswer(
      (_) async => '{"driver_id":"driver-1","vehicle_type":"Tricycle"}',
    );
    when(() => storage.read(key: StorageKeys.driverId))
        .thenAnswer((_) async => 'driver-1');
    expect(await sessionService.readVehicleType(), 'Tricycle');

    when(() => storage.read(key: StorageKeys.driverId))
        .thenAnswer((_) async => 'driver-2');
    expect(await sessionService.readVehicleType(), isEmpty);

    when(() => storage.read(key: StorageKeys.driverId))
        .thenAnswer((_) async => null);
    expect(await sessionService.readVehicleType(), isNull);
  });

  test('deletes the cached active ride ID', () async {
    await sessionService.clearActiveRideId();

    verify(() => storage.delete(key: StorageKeys.activeRideId)).called(1);
    verifyNever(
      () => storage.write(
        key: StorageKeys.activeRideId,
        value: any(named: 'value'),
      ),
    );
  });

  test('persists and reads the refresh token', () async {
    when(() => storage.read(key: StorageKeys.refreshToken))
        .thenAnswer((_) async => 'refresh-jwt-token');

    await sessionService.saveRefreshToken('refresh-jwt-token');

    verify(
      () => storage.write(
        key: StorageKeys.refreshToken,
        value: 'refresh-jwt-token',
      ),
    ).called(1);
    expect(await sessionService.readRefreshToken(), 'refresh-jwt-token');
  });

  test('persists and reads driver last active timestamp', () async {
    final now = DateTime.utc(2026, 11, 5, 12, 30);
    when(() => storage.read(key: StorageKeys.driverLastActive))
        .thenAnswer((_) async => now.toIso8601String());

    await sessionService.saveDriverLastActive(now);

    verify(
      () => storage.write(
        key: StorageKeys.driverLastActive,
        value: now.toIso8601String(),
      ),
    ).called(1);
    expect(await sessionService.readDriverLastActive(), now);

    await sessionService.clearDriverLastActive();
    verify(() => storage.delete(key: StorageKeys.driverLastActive)).called(1);
  });

  test(
    'clears only driver-owned session keys and cached profile keys',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'driver_id': '42',
        'driver_name': 'Test Driver',
        'driver_phone': '+639171234567',
        'driver_email': 'driver@example.com',
        'vehicle_type': 'Sedan',
        'plate_number': 'ABC-123',
        'rating': '4.9',
        'unrelated_key': 'keep-me',
      });
      final preferences = await SharedPreferences.getInstance();
      final sessionWithPrefs = SessionStore(
        storage: storage,
        preferences: preferences,
      );

      await sessionWithPrefs.clearSession();

      for (final key in const [
        StorageKeys.accessToken,
        StorageKeys.refreshToken,
        StorageKeys.driverId,
        StorageKeys.driverProfile,
        StorageKeys.driverOnlineStatus,
        StorageKeys.driverOnlineSince,
        StorageKeys.driverLastActive,
        StorageKeys.passengerId,
        StorageKeys.activeRideId,
      ]) {
        verify(() => storage.delete(key: key)).called(1);
      }
      for (final key in StorageKeys.profileCacheKeys) {
        expect(preferences.getString(key), isNull);
      }
      expect(preferences.getString('unrelated_key'), 'keep-me');
      verifyNever(() => storage.deleteAll());
    },
  );

  test('ignores a corrupted cached profile', () async {
    when(() => storage.read(key: StorageKeys.driverProfile))
        .thenAnswer((_) async => '{not json');

    expect(await sessionService.readProfile('driver-1'), isEmpty);
  });

  test('clears the active ride instead of saving a blank ID', () async {
    var cleared = 0;
    sessionService.onActiveRideCleared = () => cleared++;

    await sessionService.saveActiveRideId('  ');

    verify(() => storage.delete(key: StorageKeys.activeRideId)).called(1);
    verifyNever(
      () => storage.write(
        key: StorageKeys.activeRideId,
        value: any(named: 'value'),
      ),
    );
    expect(cleared, 1);
  });

  test('signing out deletes every signed-in key', () async {
    await sessionService.clearSession();

    for (final key in StorageKeys.signedInKeys) {
      verify(() => storage.delete(key: key)).called(1);
    }
  });

  group('restoring the session on launch', () {
    void stubSession({String? remember, String? activeRideId, String? online}) {
      when(() => storage.read(key: StorageKeys.accessToken))
          .thenAnswer((_) async => 'jwt-token');
      when(() => storage.read(key: StorageKeys.driverId))
          .thenAnswer((_) async => 'driver-1');
      when(() => storage.read(key: StorageKeys.rememberSession))
          .thenAnswer((_) async => remember);
      when(() => storage.read(key: StorageKeys.activeRideId))
          .thenAnswer((_) async => activeRideId);
      when(() => storage.read(key: StorageKeys.driverOnlineStatus))
          .thenAnswer((_) async => online);
    }

    test('keeps a remembered session', () async {
      stubSession(remember: 'true');

      expect(await sessionService.restoreSessionOnLaunch(), isTrue);
      verifyNever(() => storage.delete(key: StorageKeys.accessToken));
    });

    test('treats sessions saved before remember me as remembered', () async {
      stubSession();

      expect(await sessionService.restoreSessionOnLaunch(), isTrue);
      verifyNever(() => storage.delete(key: StorageKeys.accessToken));
    });

    test('signs out a session that was not remembered', () async {
      stubSession(remember: 'false');

      expect(await sessionService.restoreSessionOnLaunch(), isFalse);
      for (final key in StorageKeys.signedInKeys) {
        verify(() => storage.delete(key: key)).called(1);
      }
    });

    test('keeps a forgotten session during a trip', () async {
      stubSession(remember: 'false', activeRideId: 'ride-1');

      expect(await sessionService.restoreSessionOnLaunch(), isTrue);
      verifyNever(() => storage.delete(key: StorageKeys.accessToken));
    });

    test('keeps a forgotten session while the driver is online', () async {
      stubSession(remember: 'false', online: 'true');

      expect(await sessionService.restoreSessionOnLaunch(), isTrue);
      verifyNever(() => storage.delete(key: StorageKeys.accessToken));
    });

    test('reports no session when nothing is stored', () async {
      when(() => storage.read(key: StorageKeys.accessToken))
          .thenAnswer((_) async => null);
      when(() => storage.read(key: StorageKeys.driverId))
          .thenAnswer((_) async => null);

      expect(await sessionService.restoreSessionOnLaunch(), isFalse);
    });
  });

  test('saves the remember me choice', () async {
    await sessionService.saveRememberSession(false);

    verify(
      () => storage.write(key: StorageKeys.rememberSession, value: 'false'),
    ).called(1);
  });
}
