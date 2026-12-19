import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/session/storage_keys.dart';
import 'package:passenger/src/features/auth/data/repositories/session_repository_impl.dart';
import 'package:passenger/src/features/auth/domain/entities/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'restores guests when secure credentials contain only whitespace',
    () async {
      SharedPreferences.setMockInitialValues({});
      final storage = MockFlutterSecureStorage();
      when(() => storage.read(key: StorageKeys.accessToken))
          .thenAnswer((_) async => '   ');
      when(() => storage.read(key: StorageKeys.passengerId))
          .thenAnswer((_) async => '\t');
      final repository = SessionRepositoryImpl(
        secureSessionService: SessionStore(storage: storage),
        preferences: await SharedPreferences.getInstance(),
      );

      final result = await repository.restoreSession();

      expect(result, const Ok(Session.guest()));
    },
  );

  test('clears cached identity values with the secure session', () async {
    SharedPreferences.setMockInitialValues({
      'passenger_name': 'Old Passenger',
      'passenger_email': 'old@example.com',
      'passenger_phone': '+639170000001',
      'passenger_address': 'Old address',
      'passenger_gender': 'Female',
      'passenger_avatar_path': '/tmp/old-avatar.png',
      'passenger_saved_places_v1': '[{"label":"Home"}]',
      'passenger_saved_places_v1_old-account': '[{"label":"Home"}]',
      'unrelated': 'kept',
    });
    final preferences = await SharedPreferences.getInstance();
    final storage = MockFlutterSecureStorage();
    when(() => storage.readAll()).thenAnswer((_) async => {});
    when(() => storage.delete(key: any(named: 'key'))).thenAnswer((_) async {});
    final repository = SessionRepositoryImpl(
      secureSessionService: SessionStore(storage: storage),
      preferences: preferences,
    );

    final result = await repository.clearSession();

    expect(result, const Ok(Session.guest()));
    for (final key in const [
      'passenger_name',
      'passenger_email',
      'passenger_phone',
      'passenger_address',
      'passenger_gender',
      'passenger_avatar_path',
      'passenger_saved_places_v1',
      'passenger_saved_places_v1_old-account',
    ]) {
      expect(preferences.containsKey(key), isFalse, reason: key);
    }
    expect(preferences.getString('unrelated'), 'kept');
  });

  test('sign out revokes the refresh token before clearing it', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = MockFlutterSecureStorage();
    when(() => storage.readAll()).thenAnswer((_) async => {});
    final calls = <String>[];
    when(() => storage.read(key: StorageKeys.refreshToken))
        .thenAnswer((_) async {
          calls.add('read');
          return 'refresh-token';
        });
    when(() => storage.delete(key: any(named: 'key'))).thenAnswer((_) async {
      calls.add('delete');
    });
    final revoker = _RecordingRevoker(calls);
    final repository = SessionRepositoryImpl(
      secureSessionService: SessionStore(storage: storage),
      preferences: await SharedPreferences.getInstance(),
      remoteRevoker: revoker,
      unregisterPush: () async => calls.add('push'),
    );

    final result = await repository.signOut();

    expect(result, const Ok(Session.guest()));
    expect(revoker.tokens, ['refresh-token']);
    expect(calls.indexOf('push'), lessThan(calls.indexOf('revoke')));
    expect(calls.indexOf('revoke'), lessThan(calls.indexOf('delete')));
  });

  test(
    'sign out still clears the session when the server is unreachable',
    () async {
      SharedPreferences.setMockInitialValues({});
      final storage = MockFlutterSecureStorage();
      when(() => storage.readAll()).thenAnswer((_) async => {});
      when(() => storage.read(key: StorageKeys.refreshToken))
          .thenAnswer((_) async => 'refresh-token');
      final calls = <String>[];
      when(() => storage.delete(key: any(named: 'key'))).thenAnswer((_) async {
        calls.add('delete');
      });
      final repository = SessionRepositoryImpl(
        secureSessionService: SessionStore(storage: storage),
        preferences: await SharedPreferences.getInstance(),
        remoteRevoker: _RecordingRevoker(calls, fails: true),
        unregisterPush: () async => throw StateError('offline'),
      );

      final result = await repository.signOut();

      expect(result, const Ok(Session.guest()));
      expect(calls, contains('delete'));
    },
  );
}

final class _RecordingRevoker implements RemoteSessionRevoker {
  _RecordingRevoker(this.calls, {this.fails = false});

  final List<String> calls;
  final bool fails;
  final List<String?> tokens = <String?>[];

  @override
  Future<void> revoke(String? refreshToken) async {
    calls.add('revoke');
    tokens.add(refreshToken);
    if (fails) throw StateError('offline');
  }
}
