import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:driver/src/features/ride_history/presentation/pages/ride_details_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _RideRepository extends Mock implements RideRepository {}

class _HistoryRepository extends Mock implements RideHistoryRepository {}

void main() {
  testWidgets('shows driver reporting only for a completed or cancelled trip', (
    tester,
  ) async {
    final repository = _RideRepository();
    for (final status in [
      'accepted',
      'arrived',
      'in_transit',
      'cancelled',
      '',
      'completed',
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: TripDetailPage(
            key: ValueKey(status),
            sessionService: SessionStore(),
            rideRepository: repository,
            trip: {'id': 42, 'status': status},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byTooltip('Report a safety issue'),
        status == 'completed' || status == 'cancelled'
            ? findsOneWidget
            : findsNothing,
      );
    }
  });

  testWidgets('renders the hydrated passenger trip detail card', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: TripDetailPage(
          sessionService: SessionStore(),
          trip: {
            'id': 42,
            'passenger_id': 7,
            'status': 'completed',
            'created_at': '2026-08-19T10:00:00Z',
            'completed_at': DateTime.now()
                .toUtc()
                .subtract(const Duration(hours: 1))
                .toIso8601String(),
            'pickup_name': 'Mountain View',
            'dropoff_name': 'Aikido of Mountain View',

            'fare_amount': 2973,
            'distance_km': 1.8,
            'duration_minutes': 6,
            'passenger_name': 'Ana Maria',
            'passenger_phone': '+63 917 555 0101',
            'passenger_rating': 4.8,
            'passenger_feedback': 'Friendly passenger and ready at pickup.',
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mountain View'), findsOneWidget);
    expect(find.text('Aikido of Mountain View'), findsOneWidget);
    expect(find.byTooltip('Message passenger'), findsOneWidget);
    final contactButton = tester.widget<IconButton>(
      find.byKey(const ValueKey('driver-trip-contact-passenger')),
    );
    expect(contactButton.onPressed, isNotNull);
    expect(contactButton.style?.enableFeedback, isFalse);
    expect(contactButton.style?.splashFactory, NoSplash.splashFactory);
    expect(find.text('Ana Maria'), findsOneWidget);
    expect(find.text('+63 917 555 0101'), findsNothing);
    expect(find.text('4.8'), findsOneWidget);
    expect(
      find.text('Friendly passenger and ready at pickup.'),
      findsOneWidget,
    );
    expect(find.text('Ride type'), findsNothing);
    expect(find.text('Solo'), findsNothing);
    expect(find.text('RIDE TYPE'), findsNothing);
    expect(find.text('TOTAL FARE'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closes passenger contact for cancelled or expired trips', (
    tester,
  ) async {
    final closedTrips = [
      <String, dynamic>{'status': 'cancelled'},
      <String, dynamic>{
        'status': 'completed',
        'completed_at': DateTime.now()
            .toUtc()
            .subtract(const Duration(hours: 25))
            .toIso8601String(),
      },
    ];

    for (final trip in closedTrips) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: TripDetailPage(
            sessionService: SessionStore(),
            trip: {
              'id': 42,
              'passenger_id': 7,
              'created_at': '2026-08-19T10:00:00Z',
              ...trip,
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Message passenger'), findsNothing);
      expect(
        find.byKey(const ValueKey('driver-trip-contact-passenger')),
        findsNothing,
      );
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows cancellation outcome and uncollected quoted fare', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: TripDetailPage(
          sessionService: SessionStore(),
          trip: const {
            'id': 55,
            'driver_id': 12,
            'passenger_id': 7,
            'status': 'cancelled',
            'cancelled_by': 12,
            'cancellation_reason': 'road_blocked',
            'cancellation_responsibility': 'pending_review',
            'cancellation_details': 'Flooded street near market.',
            'fare_amount': 8500,
            'pickup_name': 'Market',
            'dropoff_name': 'Port',
            'created_at': '2026-12-16T08:00:00Z',
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Under review'), findsOneWidget);
    expect(find.text('Flooded street near market.'), findsOneWidget);
    expect(find.text('Quoted fare (not collected)'), findsOneWidget);
    expect(
      find.text(
        'Check Credits for any booking fee refund or cancellation penalty.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows a trip skeleton until the trip details arrive', (
    tester,
  ) async {
    final history = _HistoryRepository();
    final response = Completer<Result<Map<String, dynamic>, Failure>>();
    when(() => history.fetchTrip('42')).thenAnswer((_) => response.future);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: TripDetailLoader(
          rideId: '42',
          historyRepository: history,
          builder: (trip) => Text('Trip ${trip['id']}'),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('driver-trip-detail-loading-skeleton')),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);

    response.complete(const Ok({'id': 42}));
    await tester.pump();

    expect(find.text('Trip 42'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('driver-trip-detail-loading-skeleton')),
      findsNothing,
    );
  });
}
