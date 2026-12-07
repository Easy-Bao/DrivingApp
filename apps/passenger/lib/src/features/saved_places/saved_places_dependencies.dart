import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/saved_places/data/repositories/saved_places_repository_impl.dart';
import 'package:passenger/src/features/saved_places/domain/repositories/saved_places_repository.dart';
import 'package:passenger/src/features/saved_places/presentation/bloc/saved_places_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class SavedPlacesDependencies {
  SavedPlacesDependencies({
    required this._preferences,
    required this._sessionStore,
  });

  final SharedPreferences _preferences;
  final SessionStore _sessionStore;

  late final SavedPlacesRepository repository = SavedPlacesRepositoryImpl(
    preferences: _preferences,
    sessionService: _sessionStore,
  );

  late final SavedPlacesCubit savedPlacesCubit = SavedPlacesCubit(
    repository: repository,
  );
}
