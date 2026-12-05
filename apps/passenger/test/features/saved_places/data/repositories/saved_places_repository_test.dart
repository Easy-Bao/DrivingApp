import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/saved_places/data/repositories/saved_places_repository_impl.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';
import 'package:passenger/src/features/saved_places/domain/repositories/saved_places_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storageKey = 'passenger_saved_places_v1';
  const scopedKey = '${storageKey}_passenger-a';
  const storage = FlutterSecureStorage();
  late SessionStore session;
  late SavedPlacesRepository repository;
  late SharedPreferences preferences;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = await SharedPreferences.getInstance();
    session = SessionStore(storage: storage);
    await session.savePassengerId('passenger-a');
    repository = SavedPlacesRepositoryImpl(
      preferences: preferences,
      sessionService: session,
    );
  });

  test('empty storage is treated as no saved places', () async {
    expect(await repository.loadPlaces(), isEmpty);
  });

  test('malformed storage is cleared instead of shown as an error', () async {
    await preferences.setString(scopedKey, '{invalid json');

    expect(await repository.loadPlaces(), isEmpty);
    expect(preferences.getString(scopedKey), isNull);
  });

  test('saved places survive a write and read round trip', () async {
    await repository.savePlaces(const [
      SavedPlace(
        label: 'Home',
        iconName: 'house',
        savedAddress: 'Mountain View',
        latitude: 14.5995,
        longitude: 120.9842,
        isDefault: true,
      ),
    ]);

    final stored = await repository.loadPlaces();
    expect(stored.single.label, 'Home');
    expect(stored.single.savedAddress, 'Mountain View');
    expect(stored.single.latitude, 14.5995);
    expect(stored.single.isDefault, isTrue);
    expect(preferences.getKeys(), isEmpty);
    expect(await storage.read(key: scopedKey), isNotNull);
  });

  test('skips a single malformed item instead of discarding all valid saved places', () async {
    await preferences.setString(
      scopedKey,
      jsonEncode([
        'corrupt-entry',
        {
          'label': 'Home',
          'iconName': 'house',
          'savedAddress': 'Mountain View',
          'latitude': 14.5995,
          'longitude': 120.9842,
          'isDefault': true,
        },
      ]),
    );

    final stored = await repository.loadPlaces();
    expect(stored, hasLength(1));
    expect(stored.single.label, 'Home');
  });

  test(
    'isolates saved places per passenger id and migrates legacy storage',
    () async {
      await preferences.setString(
        scopedKey,
        jsonEncode([
          {
            'label': 'Home',
            'iconName': 'house',
            'savedAddress': 'Legacy Home',
            'isDefault': true,
          },
        ]),
      );

      final migrated = await repository.loadPlaces();
      expect(migrated.single.savedAddress, 'Legacy Home');
      expect(preferences.getString(scopedKey), isNull);
      expect(await storage.read(key: scopedKey), isNotNull);

      await session.savePassengerId('passenger-b');
      expect(await repository.loadPlaces(), isEmpty);
    },
  );

  test('unremembered sessions keep saved places only in memory', () async {
    await session.configurePersistence(rememberMe: false);
    await session.savePassengerId('passenger-a');
    await repository.savePlaces(const [
      SavedPlace(label: 'Home', iconName: 'house'),
    ]);

    expect((await repository.loadPlaces()).single.label, 'Home');
    expect(await storage.readAll(), isEmpty);
    expect(preferences.getKeys(), isEmpty);

    await session.clearAll();
    expect(await repository.loadPlaces(), isEmpty);
  });

  test(
    'does not give an unscoped legacy address to the current account',
    () async {
      await preferences.setString(
        storageKey,
        '[{"label":"Home","iconName":"house"}]',
      );

      expect(await repository.loadPlaces(), isEmpty);
      expect(preferences.getKeys(), isEmpty);
    },
  );
}
