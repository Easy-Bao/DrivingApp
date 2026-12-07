import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/booking/presentation/pages/map_pin_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'search destination route uses a fade transition instead of a horizontal slide',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final preferences = await SharedPreferences.getInstance();
      final dependencies = AppDependencies(preferences: preferences);
      addTearDown(() async {
        await dependencies.bookingDraftCubit.close();
        await dependencies.lifecycleCoordinator.dispose();
        await dependencies.networkAvailability.dispose();
      });

      late AppTransitionPage<void> searchPage;
      final router = GoRouter(
        initialLocation: const SearchDestinationRoute().location,
        routes: [
          GoRoute(
            path: BookingRoutes.fullSearchDestinationPath,
            pageBuilder: (context, state) {
              searchPage = const SearchDestinationRoute().buildPage(
                context,
                state,
              ) as AppTransitionPage<void>;
              return AppTransitionPage<void>.none(
                key: state.pageKey,
                child: Builder(
                  builder: (context) => KeyedSubtree(
                    key: const ValueKey('search-transition'),
                    child: searchPage.buildTransition(
                      context,
                      const AlwaysStoppedAnimation<double>(0.5),
                      const AlwaysStoppedAnimation<double>(0),
                      const SizedBox.expand(key: ValueKey('search-child')),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AppDependenciesScope(
          dependencies: dependencies,
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );

      expect(searchPage.transitionKind, AppPageTransitionKind.fade);
      expect(searchPage.transitionDuration, AppTransitions.fadeDuration);

      final transitionScope = find.byKey(const ValueKey('search-transition'));
      expect(
        find.descendant(
          of: transitionScope,
          matching: find.byType(SlideTransition),
        ),
        findsNothing,
      );
      final fadeTransition = tester.widget<FadeTransition>(
        find.descendant(
          of: transitionScope,
          matching: find.byType(FadeTransition),
        ),
      );
      expect(
        fadeTransition.opacity.value,
        closeTo(Curves.easeOutCubic.transform(0.5), 1e-6),
      );
    },
  );

  test(
    'map pin route named constructors map to expected query flags and flow',
    () {
      const pickup = MapPinRoute.pickup();
      const destination = MapPinRoute.destination();
      const savedPlace = MapPinRoute.savedPlace();

      expect(pickup.flow, MapPinFlow.pickup);
      expect(pickup.location, BookingRoutes.fullMapPinPath);

      expect(destination.flow, MapPinFlow.destination);
      expect(
        destination.location,
        '${BookingRoutes.fullMapPinPath}?destination=1',
      );

      expect(savedPlace.flow, MapPinFlow.savedPlace);
      expect(
        savedPlace.location,
        '${BookingRoutes.fullMapPinPath}?savedPlace=1',
      );
    },
  );

  test('search destination route encodes query flags with preserved names', () {
    const route = SearchDestinationRoute(
      pickupAddress: 'Main St',
      autofocusSearch: true,
      returnToMapPin: true,
    );
    final uri = Uri.parse(route.location);
    expect(uri.path, BookingRoutes.fullSearchDestinationPath);
    expect(uri.queryParameters['pickupAddress'], 'Main St');
    expect(uri.queryParameters['focus'], '1');
    expect(uri.queryParameters['returnToMapPin'], '1');
  });
}
