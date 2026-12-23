import 'package:core_domain/core_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads a review with its day', () {
    final review = DriverReview.fromJson(const {
      'passenger_name': 'Bea S.',
      'rating': 4.5,
      'comment': ' On time. ',
      'created_at': '2026-12-20',
    });

    expect(
      review,
      DriverReview(
        passengerName: 'Bea S.',
        rating: 4.5,
        comment: 'On time.',
        createdAt: DateTime(2026, 12, 20),
      ),
    );
    expect(review.displayDate, 'Dec 20, 2026');
    expect(review.hasValidRating, isTrue);
  });

  test('falls back when details are missing or malformed', () {
    final review = DriverReview.fromJson(const {
      'passenger_name': ' ',
      'rating': 'high',
      'created_at': 'yesterday',
    });

    expect(review, const DriverReview());
    expect(review.passengerName, 'Passenger');
    expect(review.displayDate, isEmpty);
    expect(review.hasValidRating, isFalse);
  });
}
