import 'package:core_domain/src/internal/json_parsing.dart';

const int seatsPerDriver = 5;
const int maxPassengersPerBooking = seatsPerDriver;

int passengerCountOrOne(Object? value) =>
    (readRoundedInt(value) ?? 1).clamp(1, maxPassengersPerBooking);

int seatsLeftAfter(int peopleOnBoard) =>
    (seatsPerDriver - peopleOnBoard).clamp(0, seatsPerDriver);

String passengerCountLabel(int count) =>
    count == 1 ? '1 person' : '$count people';
