import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/core/telemetry/background_telemetry.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/pages/destination_map_page.dart';
import 'package:passenger/src/features/booking/presentation/pages/map_pin_page.dart';
import 'package:passenger/src/features/booking/presentation/pages/ride_selection_page.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockBackgroundTelemetry extends Mock implements BackgroundTelemetry {}

void main() {
  testWidgets(
    'search destination route uses a fade transition instead of a horizontal slide',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final preferences = await SharedPreferences.getInstance();
      dotenv.loadFromString(envString: 'API_BASE_URL=http://127.0.0.1:8080');
      addTearDown(dotenv.clean);
      final telemetry = _MockBackgroundTelemetry();
      when(telemetry.stopRideTelemetry).thenAnswer((_) async {});
      final dependencies = AppDependencies(
        preferences: preferences,
        dio: Dio(),
        backgroundTelemetry: telemetry,
      );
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
        closeTo(AppMotion.easeOut.transform(0.5), 1e-6),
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

  testWidgets(
    'destination map route rejects non-finite coordinates and accepts finite ones',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final preferences = await SharedPreferences.getInstance();
      dotenv.loadFromString(envString: 'API_BASE_URL=http://127.0.0.1:8080');
      addTearDown(dotenv.clean);
      final telemetry = _MockBackgroundTelemetry();
      when(telemetry.stopRideTelemetry).thenAnswer((_) async {});
      final dependencies = AppDependencies(
        preferences: preferences,
        dio: Dio(),
        backgroundTelemetry: telemetry,
      );
      addTearDown(() async {
        await dependencies.bookingDraftCubit.close();
        await dependencies.lifecycleCoordinator.dispose();
        await dependencies.networkAvailability.dispose();
      });

      final router = GoRouter(
        initialLocation:
            '${BookingRoutes.fullDestinationMapPath}?lat=NaN&lng=121',
        routes: bookingRoutes,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AppDependenciesScope(
          dependencies: dependencies,
          child: MaterialApp.router(theme: AppTheme.main, routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Unable to load this place. Try again.'),
        findsOneWidget,
      );

      router.go('${BookingRoutes.fullDestinationMapPath}?lat=14&lng=Infinity');
      await tester.pumpAndSettle();

      expect(
        find.text('Unable to load this place. Try again.'),
        findsOneWidget,
      );

      final destinationMapRoute = bookingRoutes.whereType<GoRoute>().firstWhere(
        (route) => route.name == BookingRoutes.destinationMap,
      );
      late AppTransitionPage<void> validPage;
      final validRouter = GoRouter(
        initialLocation:
            '${BookingRoutes.fullDestinationMapPath}?lat=14.6&lng=121.0&title=Clinic&subtitle=Main%20Rd',
        routes: [
          GoRoute(
            path: BookingRoutes.fullDestinationMapPath,
            pageBuilder: (context, state) {
              validPage = destinationMapRoute.pageBuilder!(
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
      addTearDown(validRouter.dispose);

      await tester.pumpWidget(
        AppDependenciesScope(
          dependencies: dependencies,
          child: MaterialApp.router(
            theme: AppTheme.main,
            routerConfig: validRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(validPage.child, isA<DestinationMapPage>());
      final mapPage = validPage.child as DestinationMapPage;
      expect(mapPage.destinationLat, 14.6);
      expect(mapPage.destinationLng, 121.0);
      expect(mapPage.placeName, 'Clinic');
      expect(mapPage.placeSubtitle, 'Main Rd');
    },
  );

  testWidgets(
    'ride selection route validates query coordinates and preserves query fallbacks',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final preferences = await SharedPreferences.getInstance();
      dotenv.loadFromString(envString: 'API_BASE_URL=http://127.0.0.1:8080');
      addTearDown(dotenv.clean);
      final telemetry = _MockBackgroundTelemetry();
      when(telemetry.stopRideTelemetry).thenAnswer((_) async {});
      when(telemetry.stop).thenAnswer((_) async {});
      final dependencies = AppDependencies(
        preferences: preferences,
        dio: Dio(),
        backgroundTelemetry: telemetry,
      );

      final invalidRouter = GoRouter(
        initialLocation:
            '${BookingRoutes.fullRideSelectionPath}?destinationName=Clinic&destinationLat=NaN&destinationLng=121',
        routes: bookingRoutes,
      );

      await tester.pumpWidget(
        AppDependenciesScope(
          dependencies: dependencies,
          child: MaterialApp.router(
            theme: AppTheme.main,
            routerConfig: invalidRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Unable to load your trip. Try again.'), findsOneWidget);

      RideSelectionPage extractSelectionPage(AppTransitionPage<void> page) {
        final profileProvider = page.child as BlocProvider<ProfileCubit>;
        final bookingProvider =
            profileProvider.child! as BlocProvider<BookingBloc>;
        return bookingProvider.child! as RideSelectionPage;
      }

      final rideSelectionRoute = bookingRoutes.whereType<GoRoute>().firstWhere(
        (route) => route.name == BookingRoutes.rideSelection,
      );
      late AppTransitionPage<void> queryBuiltPage;
      late AppTransitionPage<void> extraBuiltPage;
      final inspectionRouter = GoRouter(
        initialLocation:
            '${BookingRoutes.fullRideSelectionPath}?destinationName=Clinic&destinationLat=14&destinationLng=121&tipAmount=50&notes=Gate%202&distance=3.2%20km&duration=9%20min&distanceKm=3.2&pickupLat=Infinity&pickupLng=120.9',
        routes: [
          GoRoute(
            path: BookingRoutes.fullRideSelectionPath,
            pageBuilder: (context, state) {
              final built = rideSelectionRoute.pageBuilder!(
                context,
                state,
              ) as AppTransitionPage<void>;
              if (state.extra == null) {
                queryBuiltPage = built;
              } else {
                extraBuiltPage = built;
              }
              return AppTransitionPage<void>.none(
                key: state.pageKey,
                child: const SizedBox.shrink(),
              );
            },
          ),
        ],
      );

      await tester.pumpWidget(
        AppDependenciesScope(
          dependencies: dependencies,
          child: MaterialApp.router(
            theme: AppTheme.main,
            routerConfig: inspectionRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final queryPage = extractSelectionPage(queryBuiltPage);
      expect(queryPage.destination.name, 'Clinic');
      expect(queryPage.destination.latitude, 14.0);
      expect(queryPage.destination.longitude, 121.0);
      expect(queryPage.initialTipAmount, 50);
      expect(queryPage.initialNotes, 'Gate 2');
      expect(queryPage.distance, '3.2 km');
      expect(queryPage.duration, '9 min');
      expect(queryPage.distanceKm, 3.2);
      expect(queryPage.pickupLatitude, isNull);
      expect(queryPage.pickupLongitude, 120.9);

      inspectionRouter.go(
        '${BookingRoutes.fullRideSelectionPath}?destinationName=Clinic&destinationLat=14&destinationLng=121&tipAmount=50&notes=Gate%202&distance=3.2%20km&duration=9%20min&distanceKm=3.2',
        extra: const RideSelectionRouteExtra(
          destination: Place(
            id: 'extra-id',
            name: 'Airport',
            fullAddress: 'Airport Rd',
            latitude: 14.5,
            longitude: 121.1,
          ),
          tipAmount: 100,
          notes: 'Terminal 3',
        ),
      );
      await tester.pumpAndSettle();

      final extraPage = extractSelectionPage(extraBuiltPage);
      expect(extraPage.destination.name, 'Airport');
      expect(extraPage.initialTipAmount, 100);
      expect(extraPage.initialNotes, 'Terminal 3');
      expect(extraPage.distance, '3.2 km');
      expect(extraPage.duration, '9 min');
      expect(extraPage.distanceKm, 3.2);

      await tester.pumpWidget(const SizedBox.shrink());
      inspectionRouter.dispose();
      invalidRouter.dispose();
      unawaited(dependencies.booking.bookingBloc.close());
      unawaited(dependencies.profile.profileCubit.close());
      unawaited(dependencies.bookingDraftCubit.close());
      unawaited(dependencies.realtimeClient.dispose());
      unawaited(dependencies.lifecycleCoordinator.dispose());
      unawaited(dependencies.networkAvailability.dispose());
      await tester.pump();
    },
  );
}
