import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/router.dart';
import 'package:passenger/src/features/saved_places/saved_places_routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'registers the saved-place and add-category routes with push transition',
    (tester) async {
      final routes = passengerAppRoutes.whereType<GoRoute>();
      final addCategoryRoute = routes.singleWhere(
        (route) => route.name == SavedPlacesRoutes.addCategory,
      );
      final savedPlacesRoute = routes.singleWhere(
        (route) => route.name == SavedPlacesRoutes.places,
      );

      expect(addCategoryRoute.path, SavedPlacesRoutes.fullAddCategoryPath);
      expect(savedPlacesRoute.path, SavedPlacesRoutes.fullPlacesPath);

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final preferences = await SharedPreferences.getInstance();
      final dependencies = AppDependencies(preferences: preferences);
      addTearDown(() async {
        await dependencies.bookingDraftCubit.close();
        await dependencies.lifecycleCoordinator.dispose();
        await dependencies.networkAvailability.dispose();
      });

      late AppTransitionPage<void> addCategoryPage;
      final router = GoRouter(
        initialLocation: const AddCategoryRoute().location,
        routes: [
          GoRoute(
            path: SavedPlacesRoutes.fullAddCategoryPath,
            pageBuilder: (context, state) {
              addCategoryPage = const AddCategoryRoute().buildPage(
                context,
                state,
              ) as AppTransitionPage<void>;
              return AppTransitionPage<void>.none(
                key: state.pageKey,
                child: const SizedBox.shrink(),
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AppDependenciesScope(
          dependencies: dependencies,
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      expect(addCategoryPage.transitionKind, AppPageTransitionKind.push);
      expect(addCategoryPage.transitionDuration, AppTransitions.pushDuration);
    },
  );
}
