import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/router.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';

void main() {
  testWidgets(
    'search destination route uses a fade transition instead of a horizontal slide',
    (tester) async {
      final searchRoute = AppRouter().routes.whereType<ChildRoute>().firstWhere(
        (route) => route.name == BookingRoutes.searchDestination,
      );

      expect(searchRoute.transition, AppTransitions.fade);
      expect(searchRoute.transitionDuration, AppTransitions.fadeDuration);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Builder(
            builder: (context) {
              final route = PageRouteBuilder<void>(
                pageBuilder: (_, _, _) => const SizedBox.shrink(),
              );
              final animation = const AlwaysStoppedAnimation<double>(0.5);
              return KeyedSubtree(
                key: const ValueKey('search-transition'),
                child: searchRoute.transition!.builder(
                  route,
                  context,
                  animation,
                  const AlwaysStoppedAnimation<double>(0),
                  const SizedBox.expand(key: ValueKey('search-child')),
                ),
              );
            },
          ),
        ),
      );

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
      expect(fadeTransition.opacity.value, 0.5);
    },
  );
}
