import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/ride_history/domain/entities/ride_history_overview.dart';
import 'package:passenger/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:passenger/src/features/ride_history/presentation/bloc/ride_history/ride_history_bloc.dart';
import 'package:passenger/src/features/ride_history/presentation/widgets/ride_history_controls.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

class _MockRepository extends Mock implements RideHistoryRepository {}

RideHistory _ride(String id, String status) => RideHistory(
  id: id,
  pickup: 'Pickup',
  destination: 'Place $id',
  pickupLat: 0,
  pickupLng: 0,
  destLat: 0,
  destLng: 0,
  date: 'Aug 22',
  price: '₱100',
  status: status,
  driverId: '9',
  driverName: 'Driver',
  vehiclePlate: 'ABC 123',
  vehicleType: 'Sedan',
);

void main() {
  late _MockRepository repository;
  late RideHistoryBloc bloc;

  setUp(() async {
    repository = _MockRepository();
    when(
      () =>
          repository.fetchRideHistoryOverview('p', limit: any(named: 'limit')),
    ).thenAnswer(
      (_) async => Ok(
        RideHistoryOverview(
          rides: OffsetPage(
            items: [_ride('1', 'completed'), _ride('2', 'in_transit')],
            hasMore: true,
            nextOffset: null,
            nextCursor: 'c1',
          ),
          weeklyFareAmount: 500,
          weeklyRideCount: 1,
        ),
      ),
    );
    bloc = RideHistoryBloc(repository: repository);
    addTearDown(bloc.close);
    bloc.add(const LoadRideHistoryEvent(passengerId: 'p'));
    await bloc.stream.firstWhere((state) => state is RideHistoryLoaded);
  });

  test('a tab asks the server for its rides and keeps active rides', () async {
    when(
      () => repository.fetchRideHistory(
        'p',
        limit: any(named: 'limit'),
        cursor: '',
        status: 'cancelled',
      ),
    ).thenAnswer(
      (_) async => Ok(
        OffsetPage(
          items: [_ride('7', 'cancelled')],
          hasMore: true,
          nextOffset: null,
          nextCursor: 'c2',
        ),
      ),
    );

    bloc.add(
      const ChangeRideHistoryFilterEvent(
        passengerId: 'p',
        filter: RideHistoryFilter.cancelled,
      ),
    );
    final loaded = await bloc.stream.firstWhere(
      (state) => state is RideHistoryLoaded && !state.isFiltering,
    ) as RideHistoryLoaded;

    expect([for (final ride in loaded.past) ride.id], ['7']);
    expect([for (final ride in loaded.upcoming) ride.id], ['2']);
    expect(loaded.weeklyRideCount, 1);
    expect(loaded.filter, RideHistoryFilter.cancelled);

    when(
      () => repository.fetchRideHistory(
        'p',
        limit: any(named: 'limit'),
        cursor: 'c2',
        status: 'cancelled',
      ),
    ).thenAnswer(
      (_) async => Ok(
        OffsetPage(
          items: [_ride('3', 'cancelled')],
          hasMore: false,
          nextOffset: null,
        ),
      ),
    );
    bloc.add(const LoadMoreRideHistoryEvent(passengerId: 'p'));
    final more = await bloc.stream.firstWhere(
      (state) => state is RideHistoryLoaded && !state.isLoadingMore,
    ) as RideHistoryLoaded;

    expect([for (final ride in more.past) ride.id], ['7', '3']);
    expect(more.hasMore, isFalse);
  });

  test('a failed tab filter can be retried with load more', () async {
    when(
      () => repository.fetchRideHistory(
        'p',
        limit: any(named: 'limit'),
        cursor: '',
        status: 'completed',
      ),
    ).thenAnswer((_) async => const Err(NetworkFailure('offline')));

    bloc.add(
      const ChangeRideHistoryFilterEvent(
        passengerId: 'p',
        filter: RideHistoryFilter.completed,
      ),
    );
    final failed = await bloc.stream.firstWhere(
      (state) => state is RideHistoryLoaded && !state.isFiltering,
    ) as RideHistoryLoaded;

    expect(failed.filter, RideHistoryFilter.completed);
    expect(failed.loadMoreError, isNotNull);
    expect(failed.hasMore, isTrue);
    expect(failed.nextCursor, '');
  });
}
