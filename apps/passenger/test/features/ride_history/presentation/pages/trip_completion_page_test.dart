import 'dart:async';

import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/driver_profile/domain/entities/driver_review.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_details/ride_details_cubit.dart';
import 'package:passenger/src/features/ride_history/presentation/pages/trip_completion_page.dart';
import 'package:passenger/src/features/ride_history/ride_history_routes.dart';
import 'package:skeletonizer/skeletonizer.dart';

class _TrackRepository extends Mock implements TrackRepository {}

class _SessionStore extends Mock implements SessionStore {}

class _ProfileRepository extends Mock implements DriverProfileRepository {}

const _ride = RideSnapshot(
  id: 'ride-1',
  status: 'completed',
  pickupName: 'Pickup',
  dropoffName: 'Destination',
  driverId: 'driver-1',
  driverName: 'Alex Driver',
  fareAmount: 18500,
);

void main() {
  late _ProfileRepository profile;
  late RideDetailsCubit cubit;
  late GoRouter router;

  setUp(() {
    final track = _TrackRepository();
    final session = _SessionStore();
    profile = _ProfileRepository();
    when(() => track.fetchRide('ride-1'))
        .thenAnswer((_) async => const Ok(_ride));
    when(() => track.fetchCounterparty('ride-1'))
        .thenAnswer((_) async => const Err(NetworkFailure('Unavailable')));
    when(() => session.readPassengerId())
        .thenAnswer((_) async => 'passenger-1');
    when(() => profile.fetchMyRideReview('ride-1'))
        .thenAnswer((_) async => const Ok<DriverReview?, Failure>(null));
    when(
      () => profile.submitReview(
        driverId: 'driver-1',
        rideId: 'ride-1',
        rating: any(named: 'rating'),
        comment: any(named: 'comment'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    cubit = RideDetailsCubit(
      repository: track,
      sessionService: session,
      profileRepository: profile,
    );
    router = GoRouter(
      initialLocation: '/completed',
      routes: [
        GoRoute(
          path: const HomeRoute().location,
          builder: (_, _) => const Scaffold(body: Text('Home')),
        ),
        GoRoute(
          path: '/completed',
          builder: (_, _) =>
              TripCompletionPage(ride: _ride, detailsCubit: cubit),
        ),
        GoRoute(
          path: const RideDetailsRoute().location,
          builder: (context, state) {
            final extra = state.extra! as RideDetailsRouteExtra;
            expect(extra.initialRide, _ride);
            expect(extra.showRatingAction, isFalse);
            return Scaffold(
              appBar: AppBar(title: const Text('Receipt')),
              body: TextButton(
                onPressed: () => context.pop(),
                child: const Text('Back to completion'),
              ),
            );
          },
        ),
      ],
    );
  });
  tearDown(() => router.dispose());

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.main, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the stars as a skeleton while the review loads', (
    tester,
  ) async {
    final review = Completer<Result<DriverReview?, Failure>>();
    when(() => profile.fetchMyRideReview('ride-1'))
        .thenAnswer((_) => review.future);

    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.main, routerConfig: router),
    );
    await tester.pump();
    await tester.pump();

    Skeletonizer stars() => tester.widget<Skeletonizer>(
      find.byKey(const ValueKey<String>('passenger-review-stars')),
    );
    expect(stars().enabled, isTrue);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    review.complete(const Ok<DriverReview?, Failure>(null));
    await tester.pumpAndSettle();

    expect(stars().enabled, isFalse);
    await tester.tap(find.byTooltip('4 stars'));
    await tester.pump();
    expect(find.text('Comment (optional)'), findsOneWidget);
  });

  testWidgets('completion has one finish action and no mandatory rating', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Ride completed'), findsOneWidget);
    final routeTimeline = tester.widget<CompactRouteTimeline>(
      find.byType(CompactRouteTimeline),
    );
    expect(routeTimeline.pickup, 'Pickup');
    expect(routeTimeline.dropoff, 'Destination');
    expect(find.text('₱185.00'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Comment (optional)'), findsNothing);
    expect(find.text('Trip details'), findsNothing);
    expect(find.text('Submit rating'), findsNothing);
    expect(find.text('Not now'), findsNothing);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    verifyNever(
      () => profile.submitReview(
        driverId: any(named: 'driverId'),
        rideId: any(named: 'rideId'),
        rating: any(named: 'rating'),
        comment: any(named: 'comment'),
      ),
    );
  });

  testWidgets('selected stars reveal feedback and Done saves exactly once', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('2 stars'));
    await tester.pump();
    await tester.enterText(
      find.byType(TextField),
      'Please drive more carefully',
    );
    await tester.tap(find.text('Done'));
    await tester.tap(find.text('Done'), warnIfMissed: false);
    await tester.pumpAndSettle();
    verify(
      () => profile.submitReview(
        driverId: 'driver-1',
        rideId: 'ride-1',
        rating: 2,
        comment: 'Please drive more carefully',
      ),
    ).called(1);
    expect(find.text('Home'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('failed rating keeps the draft and offers retry through Done', (
    tester,
  ) async {
    when(
      () => profile.submitReview(
        driverId: 'driver-1',
        rideId: 'ride-1',
        rating: 2,
        comment: 'Too fast',
      ),
    ).thenAnswer(
      (_) async => const Err(NetworkFailure('Unable to save feedback.')),
    );
    await open(tester);
    await tester.tap(find.byTooltip('2 stars'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Too fast');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsNothing);
    expect(find.text('Too fast'), findsOneWidget);
    expect(cubit.state.ratingErrorMessage, isNotNull);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('optional receipt preserves the rating draft on return', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('4 stars'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Comfortable ride');
    await tester.ensureVisible(find.text('View receipt'));
    await tester.tap(find.text('View receipt'));
    await tester.pumpAndSettle();
    expect(find.text('Receipt'), findsOneWidget);
    await tester.tap(find.text('Back to completion'));
    await tester.pumpAndSettle();
    expect(find.text('Comfortable ride'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('completion scrolls with large text on a compact viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.main,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('5 stars'));
    await tester.tap(find.byTooltip('5 stars'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('closing after tapping stars does not submit a rating', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('5 stars'));
    await tester.pump();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    verifyNever(
      () => profile.submitReview(
        driverId: any(named: 'driverId'),
        rideId: any(named: 'rideId'),
        rating: any(named: 'rating'),
        comment: any(named: 'comment'),
      ),
    );
  });

  testWidgets('returnToReceipt mode hides View receipt and pops review', (
    tester,
  ) async {
    DriverReview? returnedReview;
    final ratingRouter = GoRouter(
      initialLocation: '/receipt',
      routes: [
        GoRoute(
          path: '/receipt',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  returnedReview = await context.push<DriverReview>('/rate');
                },
                child: const Text('Open rating'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/rate',
          builder: (_, _) => TripCompletionPage(
            ride: _ride,
            detailsCubit: cubit,
            returnToReceipt: true,
          ),
        ),
      ],
    );
    addTearDown(ratingRouter.dispose);

    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.main, routerConfig: ratingRouter),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open rating'));
    await tester.pumpAndSettle();

    expect(find.text('Rate your ride'), findsOneWidget);
    expect(find.text('Ride completed'), findsNothing);
    expect(find.text('View receipt'), findsNothing);

    await tester.tap(find.byTooltip('5 stars'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Open rating'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(returnedReview?.rating, 5);
  });

  testWidgets('keeps provider-owned cubit loaded across parent rebuilds', (
    tester,
  ) async {
    final rebuildNotifier = ValueNotifier<int>(0);
    addTearDown(rebuildNotifier.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider<RideDetailsCubit>(
          create: (_) => cubit,
          child: ValueListenableBuilder<int>(
            valueListenable: rebuildNotifier,
            builder: (_, _, _) => const TripCompletionPage(ride: _ride),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    rebuildNotifier.value++;
    await tester.pumpAndSettle();

    expect(cubit.isClosed, isFalse);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.byTooltip('4 stars'));
    await tester.pump();
    expect(find.text('Comment (optional)'), findsOneWidget);
  });

  testWidgets(
    'replacing detailsCubit closes the old cubit and loads the new one',
    (tester) async {
      final track = _TrackRepository();
      final session = _SessionStore();
      when(() => track.fetchRide('ride-1'))
          .thenAnswer((_) async => const Ok(_ride));
      when(() => track.fetchCounterparty('ride-1'))
          .thenAnswer((_) async => const Err(NetworkFailure('Unavailable')));
      when(() => session.readPassengerId())
          .thenAnswer((_) async => 'passenger-1');

      final replacementCubit = RideDetailsCubit(
        repository: track,
        sessionService: session,
        profileRepository: profile,
      );
      final activeCubit = ValueNotifier<RideDetailsCubit>(cubit);
      addTearDown(activeCubit.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: ValueListenableBuilder<RideDetailsCubit>(
            valueListenable: activeCubit,
            builder: (_, current, _) =>
                TripCompletionPage(ride: _ride, detailsCubit: current),
          ),
        ),
      );
      await tester.pumpAndSettle();

      activeCubit.value = replacementCubit;
      await tester.pumpAndSettle();

      expect(cubit.isClosed, isTrue);
      expect(replacementCubit.isClosed, isFalse);
      expect(replacementCubit.state.hasLoadedReview, isTrue);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.tap(find.byTooltip('5 stars'));
      await tester.pump();
      expect(find.text('Comment (optional)'), findsOneWidget);
    },
  );
}
