import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place_identity.dart';
import 'package:passenger/src/features/saved_places/domain/repositories/saved_places_repository.dart';
import 'package:passenger/src/features/saved_places/presentation/bloc/saved_places_cubit.dart';

class _MockRepository extends Mock implements SavedPlacesRepository {}

void main() {
  test('older places get ids and repeated names get a number', () {
    var next = 0;
    final result = ensureSavedPlaceIdentity(const [
      SavedPlace(label: 'Home', iconName: 'house'),
      SavedPlace(id: 'a', label: 'Gym', iconName: 'dumbbell'),
      SavedPlace(id: 'a', label: 'gym', iconName: 'dumbbell'),
      SavedPlace(id: 'b', label: 'Home', iconName: 'house'),
    ], newId: () => 'new-${next++}');

    expect(result.changed, isTrue);
    expect([for (final p in result.places) p.id], ['new-0', 'a', 'new-1', 'b']);
    expect(
      [for (final p in result.places) p.label],
      ['Home', 'Gym', 'gym 2', 'Home 2'],
    );
  });

  test('a list that is already unique is left alone', () {
    final result = ensureSavedPlaceIdentity(const [
      SavedPlace(id: 'a', label: 'Home', iconName: 'house'),
      SavedPlace(id: 'b', label: 'Gym', iconName: 'dumbbell'),
    ]);

    expect(result.changed, isFalse);
  });

  test('name checks ignore case and spaces', () {
    expect(isSavedPlaceLabelTaken(const ['Gym'], ' GYM '), isTrue);
    expect(isSavedPlaceLabelTaken(const ['Gym'], 'Gym 2'), isFalse);
    expect(isSingletonSavedPlaceLabel('work'), isTrue);
  });

  group('cubit', () {
    late _MockRepository repository;
    late SavedPlacesCubit cubit;

    setUp(() {
      repository = _MockRepository();
      when(() => repository.loadPlaces()).thenAnswer(
        (_) async => const [
          SavedPlace(
            id: 'home',
            label: 'Home',
            iconName: 'house',
            savedAddress: 'Old street',
            isDefault: true,
          ),
          SavedPlace(id: 'gym', label: 'Gym', iconName: 'dumbbell'),
        ],
      );
      when(() => repository.savePlaces(any())).thenAnswer((_) async {});
      cubit = SavedPlacesCubit(repository: repository);
      addTearDown(cubit.close);
    });

    test('adding Home again updates the Home place', () async {
      await cubit.loadPlaces();

      await cubit.addPlace(
        const SavedPlace(
          label: 'home',
          iconName: 'house',
          savedAddress: 'New street',
        ),
      );

      expect(cubit.state.places, hasLength(2));
      final home = cubit.state.places.first;
      expect(home.id, 'home');
      expect(home.savedAddress, 'New street');
      expect(home.isDefault, isTrue);
    });

    test('renaming keeps the id and position', () async {
      await cubit.loadPlaces();

      await cubit.replacePlace(
        cubit.indexOfId('gym'),
        const SavedPlace(label: 'Pool', iconName: 'waves'),
      );

      expect(cubit.state.places[1].id, 'gym');
      expect(cubit.state.places[1].label, 'Pool');
    });

    test('places saved before ids existed are given ids and saved', () async {
      when(() => repository.loadPlaces()).thenAnswer(
        (_) async => const [
          SavedPlace(label: 'Gym', iconName: 'dumbbell', isDefault: true),
        ],
      );

      await cubit.loadPlaces();

      expect(cubit.state.places.single.id, isNotEmpty);
      verify(() => repository.savePlaces(any())).called(1);
    });
  });
}
