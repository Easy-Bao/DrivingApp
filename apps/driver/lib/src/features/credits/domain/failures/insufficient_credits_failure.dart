import 'package:foundation/foundation.dart';

final class InsufficientCreditsFailure extends BusinessRuleFailure {
  const InsufficientCreditsFailure()
    : super('Top up your credits to take bookings.');
}
