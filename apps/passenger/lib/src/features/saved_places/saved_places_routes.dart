import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

  final AddCategoryRouteExtra? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final data = $extra ?? const AddCategoryRouteExtra();
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: AddCategoryPage(
        initialPlace: data.place,
        initialLabel: data.initialLabel,
        initialIconName: data.initialIconName,
        isEditing: data.isEditing,
        takenLabels: data.takenLabels,
      ),
    );
  }
}
