import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/features/saved_places/presentation/bloc/saved_places_cubit.dart';
import 'package:passenger/src/features/saved_places/presentation/pages/add_saved_place_page.dart';
import 'package:passenger/src/features/saved_places/presentation/pages/saved_places_page.dart';

part 'saved_places_routes.g.dart';

abstract final class SavedPlacesRoutes {
  static const String places = 'SavedPlaces';
  static const String placesPath = 'account/saved-places';
  static const String fullPlacesPath =
      '${AppRoutes.passengerModulePath}$placesPath';
  static const String addCategory = 'AddCategory';
  static const String addCategoryPath = 'home/add-category';
  static const String fullAddCategoryPath =
      '${AppRoutes.passengerModulePath}$addCategoryPath';
}

List<RouteBase> get savedPlacesRoutes => $appRoutes;

final class AddCategoryRouteExtra {
  const AddCategoryRouteExtra({
    this.place,
    this.initialLabel,
    this.initialIconName,
    this.isEditing = false,
    this.takenLabels = const <String>[],
  });

  final Place? place;
  final String? initialLabel;
  final String? initialIconName;
  final bool isEditing;
  final Iterable<String> takenLabels;
}

@TypedGoRoute<SavedPlacesRoute>(
  path: SavedPlacesRoutes.fullPlacesPath,
  name: SavedPlacesRoutes.places,
)
class SavedPlacesRoute extends GoRouteData with $SavedPlacesRoute {
  const SavedPlacesRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: BlocProvider<SavedPlacesCubit>.value(
          value: context.dependencies.savedPlaces.savedPlacesCubit,
          child: const SavedPlacePage(),
        ),
      );
}

@TypedGoRoute<AddCategoryRoute>(
  path: SavedPlacesRoutes.fullAddCategoryPath,
  name: SavedPlacesRoutes.addCategory,
)
class AddCategoryRoute extends GoRouteData with $AddCategoryRoute {
  const AddCategoryRoute({this.$extra});

  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final AddCategoryRouteExtra resolved = switch ($extra) {
      final AddCategoryRouteExtra data => data,
      _ => _addCategoryExtraFromLegacy($extra),
    };
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: AddCategoryPage(
        initialPlace: resolved.place,
        initialLabel: resolved.initialLabel,
        initialIconName: resolved.initialIconName,
        isEditing: resolved.isEditing,
        takenLabels: resolved.takenLabels,
      ),
    );
  }
}

AddCategoryRouteExtra _addCategoryExtraFromLegacy(Object? value) {
  final extra = SafeRouteExtra.asMap(value);
  return AddCategoryRouteExtra(
    place: extra['place'] as Place?,
    initialLabel: extra['initialLabel'] as String?,
    initialIconName: extra['initialIconName'] as String?,
    isEditing: extra['isEditing'] as bool? ?? false,
    takenLabels: switch (extra['takenLabels']) {
      final Iterable<Object?> labels => labels.whereType<String>(),
      _ => const <String>[],
    },
  );
}
