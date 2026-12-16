import 'package:foundation/foundation.dart';

class const NoDriversAvailableFailure() extends Failure {
  this : super('No drivers nearby');
}

class const RouteCalculationFailure() extends Failure {
  this
    : super("Couldn't calculate route and fare. Re-select your destination.");
}

class const BookingPausedFailure([super.message = defaultMessage])
    extends BusinessRuleFailure {
  static const defaultMessage =
      'Booking is paused after several cancellations. Try again later.';
}
