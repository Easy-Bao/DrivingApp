import 'package:driver/src/features/ride_history/presentation/pages/ride_details_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a cancelled trip says who cancelled it and why', () {
    final facts = tripFacts({
      'status': 'cancelled',
      'driver_id': 9,
      'passenger_id': 4,
      'cancelled_by': 4,
      'cancellation_reason': 'changed_plans',
      'duration_minutes': 75.4,
    });

    expect(facts, [
      ('Duration', '1 h 15 min'),
      ('Cancelled by', 'Passenger'),
      ('Reason', 'Changed plans'),
    ]);
  });

  test('a completed trip lists only what it has', () {
    expect(tripFacts({'status': 'completed', 'duration_minutes': 12}), [
      ('Duration', '12 min'),
    ]);
    expect(tripFacts({'status': 'completed'}), isEmpty);
  });
}
